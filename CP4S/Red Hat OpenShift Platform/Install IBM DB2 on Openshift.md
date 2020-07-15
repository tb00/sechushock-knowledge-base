[metadata]: # (/*
Title: Install IBM DB2 relational database on Openshift
Description: DB2 installation guide on Openshift for demo and lab environment 
Date: 2020-07-15
Author: Tamas Bures
Modified: 2020-07-15
Product: Red Hat OpenShift Platform v 4.3.24 & IBM DB2 11.5.4
Template: index
*/)

# Install IBM DB2 relational database on Openshift

In this guide, I will demonstrate how to install IBM DB2 11.5.4 on Red Hat OpenShift Container Platform 4.3.24 (OCP) .

1. [Download the ibm-db2 charts from Github](https://github.com/IBM/charts/tree/master/stable/ibm-db2)
    

1. Initialize `oc` command line interface by logging into your cluster:

	```bash
	oc login -u kubeadmin -n default
	```

2. Initialize `helm` command line interface as well:

	```bash
	helm init --client-only --skip-refresh --tls
	```

3. Create a new namespace:

	```bash
	oc new-project db2
	```

4. Obtain an API token for [IBM Container Registry](https://cloud.ibm.com/login)

4. Configure shell variables, makes easier the following commands:

	```bash
    export PROJECT=db2
    export APIKEY=<obtained API key>
    export RELEASE_NAME=db2ocp
    
    # Will be used for DB2 instance user and ldap user password
    export PASSWORD=password

    # MUST BE BLOCK TYPE storage class
    export SC_CLASS=ocs-storagecluster-cephfs
    ```

5. Execute DB2 installation prerequisites

	```bash
    pre-install/clusterAdministration/createSecurityClusterPrereqs.sh
    pre-install/namespaceAdministration/createSecurityNamespacePrereqs.sh ${PROJECT}
    ```

6. Create registry access secrets:

	```bash
    oc create secret docker-registry ibm-registry --docker-server=icr.io --docker-username=iamapikey --docker-password=${APIKEY}
    oc secrets link db2u ibm-registry --for=pull
    ```

7. Create DB2 secrets:

	```bash
    oc create secret generic ${RELEASE_NAME}-db2u-ldap-bluadmin --from-literal=password="${PASSWORD}"
    oc create secret generic ${RELEASE_NAME}-db2u-instance --from-literal=password="${PASSWORD}"
    ```

8. Edit the `helm_options` file:

    - update/add: `global.nodeLabel.value=db2node`
    - update/add: `hadr.enabled="false"`
    - update/add: `rest.enabled="true"`

9. Add the following label to the nodes where to you want to install db2 services
   `icp4data=<value set in helm_options file at option 'global.nodeLabel.value'>`

10. Start installation:

	```bash
    cd common
    ./db2u-install --db-type db2oltp --namespace ${PROJECT} --release-name ${RELEASE_NAME} --storage-class ${SC_CLASS} --tls --helm-opt-file helm_options --accept-eula
    ```
 