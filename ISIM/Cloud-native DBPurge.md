---
Title: Cloud-native DBPurge
Date: 2026-12-22
Author: Tibor Bősze
---
# Cloud-native DBPurge

The `DBPurge.sh` script allows one to clean up historic workflow, reconciliation and other audit data in order to keep the database to a manageable size or meet compliance requirements that dictate removing data over a certain age. The utility has shipped with the product since the release of Tivoli Identity Manager 4.5.0 in 2003.

This article shares a cloud native approach to scheduling `DBPurge.sh` to run periodically for a containerized IVIG deployment on Kubernetes. While the approach itself is generic, the particular sequence of steps was validated on IVIG 11.0.3.1 on Kubernetes v1.36.

## Alternatives considered

The script is included in the `icr.io/isvg/identity-manager` container image under `/work/DBPurge.sh`. In a running container, connection parameters are read from the Properties files of the product, such as `enRoleDatabase.properties`, which are mounted via a ConfigMap and copied to the appropriate location during startup. Other files are also required; for example, the database admin password is protected by the product's encryption services and decrypted during retrieval, which requires a keystore.

The following alternatives have been evaluated for executing database cleanup for IVIG on a repeating schedule:

1. Schedule a small script via `crontab` on a cluster-external Linux host that establishes a session with the K8s cluster and runs `kubectl exec` to trigger `DBPurge.sh` in either the StatefulSet `isvgim` or the deployment `isvgimconfig`. This approach is far from cloud native and does not allow clean isolation along security domain boundaries.

2. Build a minimal container which runs SQL directly against the IVIG DB, then schedule this container via cloud-native Jobs. While this approach is tempting at first sight, it involves development and maintenance of yet another component. Security updates of the base OS and required software packages, certificate and key management, storage and retrieval of sensitive data, logging and monitoring all add to the size of both the initial and the ongoing effort involved. Compatibility checks on each version update make the picture even worse.

3. Schedule a small container to `kubectl exec` into either the StatefulSet `isvgim` or the deployment `isvgimconfig`. The approach fully runs on K8s, but granting a Kubernetes ServiceAccount `pods/exec` permissions across other pods is a critical security antipattern that effectively bypasses container isolation and enables lateral movement, as it does not allow granular restriction of commands that can be executed in the target container.

4. Reuse the `identity-manager` container image and ConfigMaps to create a K8s CronJob which runs `/work/DBPurge.sh` periodically. This option requires negligible effort to set up, is easy to operate, provides clean encapsulation in line with cloud-native concepts, offers an equivalent security level to IVIG itself, and is future-proof or at least upgrade-friendly. This option will be explored further.

## Getting the Job done

A K8s CronJob wraps a job template inside a recurring schedule, functioning as a factory that creates new job objects at specified intervals. The job specification contains a pod template which defines the contents of the pods that will be created, including containers and volumes. These 3 layers are reflected in the YAML manifest of a CronJob.

Let's build the CronJob following an outside-in approach!

### The skeleton of our K8s CronJob

We define a Kubernetes `CronJob` named `dbpurge` within the `isvgim` namespace to orchestrate automated daily maintenance.

We configure the schedule (`0 3 * * *`) to instantiate a `Job` daily at 03:00 (controller-manager timezone), with `suspend: false` explicitly enabling execution. To balance failure observability with cluster hygiene, we set `failedJobsHistoryLimit: 10` to retain the last ten failed `Job` objects for post-mortem diagnostics while relying on the default retention of three successful runs.

At the `Job` execution layer, we enforce a strict timeout by setting `activeDeadlineSeconds: 900`, terminating the workload if execution exceeds 15 minutes. Furthermore, we disable automated retries via `backoffLimit: 0` so that any non-zero exit code or deadline breach immediately transitions the `Job` to a terminal `Failed` state, preventing unintended duplicate operations.

In the pod template, we require all instantiated pods to be labeled `app: dbpurge` for ease of management, enabling bulk operations such as viewing logs from or deleting multiple pods. The pod specification is not included here as it will be described in detail in the next section.

```yaml
apiVersion: batch/v1
kind: CronJob
metadata:
  name: dbpurge
  namespace: isvgim
spec:
  schedule: "0 3 * * *"
  suspend: false
  failedJobsHistoryLimit: 10
  jobTemplate:
    spec:
      activeDeadlineSeconds: 900
      backoffLimit: 0
      template:
        metadata:
          labels:
            app: dbpurge
        spec:
```

### Pod template as a starting point

The pod template of `deployment/isvgimconfig` provides a straightforward starting point. It initializes the configuration but does not start WebSphere Liberty or MQ and does not use separate sidecar containers for logs.

The definition of `deployment/isvgimconfig` can either be exported directly from the K8s cluster via `kubectl get deployment/isvgimconfig -o yaml` or found under `starterkit/yaml/201-deployment-isvgimconfig.yaml`. The relevant section of the YAML structure is the part under `spec.template.spec`:

```yaml
      imagePullSecrets:
      - name: regcred
      containers:
      - name: isvgimconfig
        image: icr.io/isvg/identity-manager:11.0.3.1
        command: [ "/bin/bash", "-c", "/work/initIMContainer.sh config" ]
        imagePullPolicy: IfNotPresent
        env:
        - name: POD_IP
          valueFrom:
            fieldRef:
              apiVersion: v1
              fieldPath: status.podIP
        - name: DEBUG_INIT
          value: false
        - name: TZ
          value: ":Europe/Budapest"
        volumeMounts:
        - mountPath: /tmp/isvgimcfg
          name: config
        - mountPath: /tmp/isvgimks
          name: keystore
        - mountPath: /tmp/isvgimdata
          name: properties
      restartPolicy: Always
      volumes:
      - name: config
        configMap:
          name: isvgimconfig
      - name: keystore
        configMap:
          name: isvgimks
      - name: properties
        configMap:
          name: isvgimdata
```

**Note:** The pod templates of a CronJob and a Deployment resource are not nested at the same level within the resource definition. Using 2-space indentation per YAML level, a Deployment pod template starts at 2 spaces, while a CronJob pod template starts at 6 spaces. The fragment above has to be indented by 4 additional spaces.

```sh
tail -n+16 yaml/201-deployment-isvgimconfig.yaml | sed 's/^/    /'
```

Once indented correctly, the content can simply be appended to the skeleton from the previous section.

### Adjusting for batch mode

The pod template will need two important changes.

First, the `restartPolicy` of a job must be explicitly set to `Never` or `OnFailure`. Our use case calls for `Never` as the database cleanup should completely abort on any error.

Next, `command` has to be adjusted because `/work/initIMContainer.sh config` would initialize configuration, keystores, etc., but then enter an infinite loop waiting for interactive command execution. This behavior, while perfectly valid for the config container, would prevent us from launching further scripts automatically and assessing success based on the exit code of the additional command.

The following snippet shows a simple way to remove the infinite loop on the fly and daisy-chain the `DBPurge.sh` invocation with the arguments that match our needs. In this example, we are setting up the pod for purging workflow, audit and reconciliation data older than 90 days.

```yaml
            command: ["/bin/bash", "-c"]
            args:
            - >
              sed -i '$d' /work/initIMContainer.sh &&
              /work/initIMContainer.sh batch &&
              echo "Starting batch job" &&
              /work/DBPurge.sh -age 90 -workflow true -audit true -recon true
```

## Usage

Once the CronJob is created, pods will be created according to the schedule configured. The `suspend` field allows disabling the CronJob. Single job instances can be created on demand, based on the job template of the CronJob. The output of completed pods can be reviewed to check details. Completed pods launched by the scheduler are cleaned up automatically, keeping 3 completions by default. Manually launched jobs should be cleaned up by hand.

```console
$ kubectl apply -f dbpurge-job.yaml
$ kubectl get cronjob dbpurge
NAME      SCHEDULE    TIMEZONE   SUSPEND   ACTIVE   LAST SCHEDULE   AGE
dbpurge   0 3 * * *   <none>     False     0        <never>         5s

$ # trigger single run of the job now
$ kubectl create job dbpurge --from=cronjob/dbpurge
job.batch/dbpurge created
$ kubectl get pods -l app=dbpurge
NAME            READY   STATUS    RESTARTS   AGE
dbpurge-577lt   1/1     Running   0          14s
$ kubectl get pods -l app=dbpurge
NAME            READY   STATUS      RESTARTS   AGE
dbpurge-577lt   0/1     Completed   0          35s

$ # inspect logs of the completed job
$ kubectl logs dbpurge-577lt --tail 5
Starting batch job
Starting database cleanup processing for records completed before 2026-09-22 20:47:03 GMT
The utility cleared file content for 0 file storage records.
The utility removed records related to 0 processes, 0 audit events, and 0 reconciliations.
Database cleanup completed successfully in 3 seconds.

$ # cleanup of manually launched job (not needed for scheduled ones)
$ kubectl delete job dbpurge
```

## How to make it even better

The goal of this article is to share a compact, uncomplicated way to create and use the CronJob within existing deployments. It is a small giveaway for people willing to improve the operational aspects of their starterkit-based IVIG deployment, but only willing to take one small step towards a cloud-native approach.

It is also intended to serve as a source of inspiration for the more DevOps-minded user with hints for further improvement. A logical next step could be turning the K8s resource into a Helm template to externalize configuration even further, which could then be used to extend the Helm chart shipped with the starterkit. Another step could follow after realizing that there are multiple batch processes for periodic maintenance and generalizing this pattern to dynamically create a set of CronJobs via declarative configuration.

Spoiler alert: There is an [alternative Helm chart which enables truly declarative deployment of IVIG for GitOps driven K8s environments](https://github.com/ibm-verify/ivig-declarative-deployment). Version 2.5.6 planned for early January 2027 will include the features described above.

