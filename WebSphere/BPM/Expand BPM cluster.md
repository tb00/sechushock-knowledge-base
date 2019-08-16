# EGIS: Upgrade BPM 8.5.7 to BPM 8.6.0 CF2018.03 and expand cluster

## Switch existing BPM 8.5.7 to Java 7 from Java 6

**IBM Knowledge Center:** [Switching the edition of Java used in IBM BPM](https://www.ibm.com/support/knowledgecenter/SSFPJS_8.5.6/com.ibm.wbpm.imuc.doc/topics/tswitchjavaversion.html)

1. Stop all Java processes by stopping the servers, nodeagents and finally Dmgr.
2. Identify the Java 7 bundle name with the following command:
	
	```bash
	/opt/IBM/WebSphere/BPM85/bin/managesdk.sh -listAvailable
	```
	
	Example output:
	
	```bash
	CWSDK1003I: Available SDKs:
	CWSDK1005I: SDK name: 1.7.1_64
	CWSDK1005I: SDK name: 1.6_64 
	CWSDK1001I: Successfully performed the requested managesdk task.
	```
	
3. Set the default Java for command line environment and all **future** profiles:
	
	```bash
	/opt/IBM/WebSphere/BPM85/bin/managesdk.sh -setCommandDefault -sdkname 1.7.1_64
	/opt/IBM/WebSphere/BPM85/bin/managesdk.sh -setNewProfileDefault -sdkname 1.7.1_64
	```
	
4. To switch Java SDK for existing profiles	, shutdown the servers, nodeagents and deployment manager as well.
5. Change Java version for deployment manager:
	
	```bash
	/opt/IBM/WebSphere/BPM85/bin/managesdk.sh \ 
		-enableProfile \ 
		-profileName BPM85ProdManager \ 
		-sdk_name 1.7.1_64
	```

6. Start the Deployment Manager:

	```bash
	/opt/IBM/WebSphere/BPM85/profiles/BPM85ProdManager/bin/startManager.sh
	```

7. Manually synchronize the managed nodes:

	```bash
	/opt/IBM/WebSphere/BPM85/bin/syncNode.sh tgypsapp01.egis.hu 8882 \ 
		-profileName BPM85ProdCustom01 \ 
		-user lpsadmin \ 
		-password pspassw0rd
	```

8. Change Java version for the managed node:

	```bash
	/opt/IBM/WebSphere/BPM85/bin/managesdk.sh \ 
		-enableProfile \ 
		-profileName BPM85ProdCustom01 \ 
		-sdk_name 1.7.1_64 \ 
		-user lpsadmin \ 
		-password pspassw0rd
	```
9. Manually synchronize the managed nodes:

	```bash
	/opt/IBM/WebSphere/BPM85/bin/syncNode.sh tgypsapp01.egis.hu 8882 \ 
		-profileName BPM85ProdCustom01 \ 
		-user lpsadmin \ 
		-password pspassw0rd
	```

10. Validate changes:

	```bash
	/opt/IBM/WebSphere/BPM85/bin/managesdk.sh -listEnabledProfileAll
	```
	
	Example output:
	
	```bash
	CWSDK1004I: Profile BPM85ProdManager :
	CWSDK1006I: PROFILE_COMMAND_SDK = 1.7.1_64
	CWSDK1008I: Node BPM85ProdManagerNode01 SDK name: 1.7.1_64
	CWSDK1009I: Server dmgr SDK name: 1.7.1_64

	CWSDK1004I: Profile BPM85ProdCustom01 :
	CWSDK1006I: PROFILE_COMMAND_SDK = 1.7.1_64
	CWSDK1008I: Node BPM85ProdCustomNode01 SDK name: 1.7.1_64
	CWSDK1009I: Server BPM85EGISProdCluster.AppTarget.server1 SDK name: 1.7.1_64
	CWSDK1009I: Server BPM85EGISProdCluster.Messaging.server1 SDK name: 1.7.1_64
	CWSDK1009I: Server BPM85EGISProdCluster.Support.server1 SDK name: 1.7.1_64
	CWSDK1009I: Server nodeagent SDK name: 1.7.1_64
	CWSDK1001I: Successfully performed the requested managesdk task.
	```
	
11. Start the environment in the right order.


## Upgrading DB2

1. Stop all Java processes by stopping the servers, nodeagents and finally Dmgr.
2. Backup DB2.
3. Upgrade DB2.
4. Upgrade DB2 related JDBC driver JAR files.
5. Start DB2.
6. Start the BPM environment in the right order.

## Upgrading BPM on primary node

1. Stop all Java processes by stopping the servers, nodeagents and finally Deployment Manager.
2. Create backup directories:

	**tgypsapp01.egis.hu**
	
	```bash
	mkdir -p /opt/backup/bpm
	```
	
	**tgypsdb01.egis.hu**

	```bash
	mkdir -p /opt/backup/db2
	```

3. Create backup from profiles and an offline backup for DB2:

	**tgypsapp01.egis.hu**
	
	```bash
	for p in BPM85ProdManager BPM85ProdCustom01; do \ 
		/opt/IBM/WebSphere/BPM85/profiles/$p/bin/backupConfig.sh /opt/backup/bpm/$p_`date +"%Y_%m_%d"`.zip \ 
		-logfile /opt/backup/bpm/$p_`date +"%Y_%m_%d"`.log
	; done
	```
	
	**tgypsdb01.egis.hu**

	```bash
	db2 backup db CMNDB to /opt/backup/db2
	```

4. Install `WAS 8.5.5 FP15` and `BPM 8.6 CF2018.03` on primary node using Installation Manager.
5. Identify the Java 8 SDK bundle name with the following command:

	```bash
	/opt/IBM/WebSphere/BPM85/bin/managesdk.sh -listAvailable
	```
	
	Example output:
	
	```bash
	CWSDK1003I: Available SDKs:
	CWSDK1005I: SDK name: 1.8_64_bundled
	CWSDK1005I: SDK name: 1.7.1_64
	CWSDK1005I: SDK name: 1.6_64 
	CWSDK1001I: Successfully performed the requested managesdk task.
	```
6. Set the default Java for command line environment and all **future** profiles:
	
	```bash
	/opt/IBM/WebSphere/BPM85/bin/managesdk.sh -setCommandDefault -sdkname 1.8_64_bundled
	/opt/IBM/WebSphere/BPM85/bin/managesdk.sh -setNewProfileDefault -sdkname 1.8_64_bundled
	```
7. Verify, that Deployment Manager and the managed node is set to the new Java. It should be set during the WAS FP installation, but double check it. If it is not set, set to Java 8.

	```bash
	/opt/IBM/WebSphere/BPM85/bin/managesdk.sh -listEnabledProfileAll
	```
	
	Example output:
	
	```bash
	CWSDK1004I: Profile BPM85ProdManager :
	CWSDK1006I: PROFILE_COMMAND_SDK = 1.8_64_bundled
	CWSDK1008I: Node BPM85ProdManagerNode01 SDK name: 1.8_64_bundled
	CWSDK1009I: Server dmgr SDK name: 1.8_64_bundled

	CWSDK1004I: Profile BPM85ProdCustom01 :
	CWSDK1006I: PROFILE_COMMAND_SDK = 1.8_64_bundled
	CWSDK1008I: Node BPM85ProdCustomNode01 SDK name: 1.8_64_bundled
	CWSDK1009I: Server BPM85EGISProdCluster.AppTarget.server1 SDK name: 1.8_64_bundled
	CWSDK1009I: Server BPM85EGISProdCluster.Messaging.server1 SDK name: 1.8_64_bundled
	CWSDK1009I: Server BPM85EGISProdCluster.Support.server1 SDK name: 1.8_64_bundled
	CWSDK1009I: Server nodeagent SDK name: 1.8_64_bundled
	CWSDK1001I: Successfully performed the requested managesdk task.
	```
	
8. Start the Deployment Manager:

	```bash
	/opt/IBM/WebSphere/BPM85/profiles/BPM85ProdManager/bin/startManager.sh
	```

9. Upgrade web server plugin.
10. Manually synchronize the managed node:

	```bash
	/opt/IBM/WebSphere/BPM85/bin/syncNode.sh tgypsapp01.egis.hu 8882 \ 
		-profileName BPM85ProdCustom01 \ 
		-user lpsadmin \ 
		-password pspassw0rd
	```

11. (OPTIONAL - if FP installation does not set the new Java for existing profiles) Enable Java 8 for the managed node:	

	```bash
	/opt/IBM/WebSphere/BPM85/bin/managesdk.sh \ 
		-enableProfile \ 
		-profileName BPM85ProdCustom01 \ 
		-sdk_name 1.8_64_bundled \ 
		-user lpsadmin \ 
		-password pspassw0rd
	```
	
11. (OPTIONAL - if FP installation does not set the new Java for existing profiles) Manually synchronize again the managed node:

	```bash
	/opt/IBM/WebSphere/BPM85/bin/syncNode.sh tgypsapp01.egis.hu 8882 \ 
		-profileName BPM85ProdCustom01 \ 
		-user lpsadmin \ 
		-password pspassw0rd
	```

10. (OPTIONAL - if FP installation does not set the new Java for existing profiles) Validate changes:

	```bash
	/opt/IBM/WebSphere/BPM85/bin/managesdk.sh -listEnabledProfileAll
	```
	
	Example output:
	
	```bash
	CWSDK1004I: Profile BPM85ProdManager :
	CWSDK1006I: PROFILE_COMMAND_SDK = 1.8_64_bundled
	CWSDK1008I: Node BPM85ProdManagerNode01 SDK name: 1.8_64_bundled
	CWSDK1009I: Server dmgr SDK name: 1.8_64_bundled

	CWSDK1004I: Profile BPM85ProdCustom01 :
	CWSDK1006I: PROFILE_COMMAND_SDK = 1.8_64_bundled
	CWSDK1008I: Node BPM85ProdCustomNode01 SDK name: 1.8_64_bundled
	CWSDK1009I: Server BPM85EGISProdCluster.AppTarget.server1 SDK name: 1.8_64_bundled
	CWSDK1009I: Server BPM85EGISProdCluster.Messaging.server1 SDK name: 1.8_64_bundled
	CWSDK1009I: Server BPM85EGISProdCluster.Support.server1 SDK name: 1.8_64_bundled
	CWSDK1009I: Server nodeagent SDK name: 1.8_64_bundled
	CWSDK1001I: Successfully performed the requested managesdk task.
	```
	
11. Start the managed node:

	```bash
	/opt/IBM/WebSphere/BPM85/profiles/BPM85ProdCustom01/bin/startNode.sh
	```
12. Start the cluster members using the admin console on Deployment Manager.

## Extend BPM with a new managed node

1. Transfer the EGIS_BPMPROD_DE.properties file to secondary node:
	
	```bash
	scp EGIS_BPMPROD_DE.properties root@tgypsapp02.egis.hu:/root/Temp/
	```
2. Edit the file and add locate the following zone:

	```bash
	################################################
	# Cluster member properties: SupClusterMember1 #
	################################################
	bpm.de.node.1.clusterMember.3.name=BPM85EGISProdCluster.Support.server01
	# The cluster this cluster member belongs to. This value should correspond to the name 
	# of a cluster defined in this file.
	bpm.de.node.1.clusterMember.3.cluster=BPM85EGISProdCluster.Support
	# The proportion of requests that are sent to this cluster member
	bpm.de.node.1.clusterMember.3.weight=2
	bpm.de.node.1.clusterMember.3.initialPortAssignment=
	
	
	ADD THE CONTENT HERE FROM THE NEXT STEP!!!!
		
	########################################
	# Database properties: BusinessSpaceDb #
	########################################
	```

3. Content to be added:

	```bash
	##########################
	# Node properties: Node2 #
	##########################
	bpm.de.node.2.name=BPM85ProdCustomNode02
	# If the host name is the same as deployment manager, this node will be created on the same computer. 
	# Do not use localhost for environments that span multiple hosts.
	bpm.de.node.2.hostname=tgypsapp02.egis.hu
	# The installation location of the BPM product.
	bpm.de.node.2.installPath=/opt/IBM/WebSphere/BPM85
	# The name of the node profile.
	bpm.de.node.2.profileName=BPM85ProdCustom02
	# To override the default port assignments for this profile, specify a starting port number 
	# for generating and assigning ports.
	bpm.de.node.2.initialPortAssignment=

	################################################
	# Cluster member properties: AppClusterMember2 #
	################################################
	bpm.de.node.2.clusterMember.1.name=BPM85EGISProdCluster.AppTarget.server02
	# The cluster this cluster member belongs to. This value should correspond to the name 
	# of a cluster defined in this file.
	bpm.de.node.2.clusterMember.1.cluster=BPM85EGISProdCluster.AppTarget
	# The proportion of requests that are sent to this cluster member
	bpm.de.node.2.clusterMember.1.weight=2
	bpm.de.node.2.clusterMember.1.initialPortAssignment=

	###############################################
	# Cluster member properties: MEClusterMember2 #
	###############################################
	bpm.de.node.2.clusterMember.2.name=BPM85EGISProdCluster.Messaging.server02
	# The cluster this cluster member belongs to. This value should correspond to the 
	# name of a cluster defined in this file.
	bpm.de.node.2.clusterMember.2.cluster=BPM85EGISProdCluster.Messaging
	# The proportion of requests that are sent to this cluster member
	bpm.de.node.2.clusterMember.2.weight=2
	bpm.de.node.2.clusterMember.2.initialPortAssignment=

	################################################
	# Cluster member properties: SupClusterMember2 #
	################################################
	bpm.de.node.2.clusterMember.3.name=BPM85EGISProdCluster.Support.server02
	# The cluster this cluster member belongs to. This value should correspond to the 
	# name of a cluster defined in this file.
	bpm.de.node.2.clusterMember.3.cluster=BPM85EGISProdCluster.Support
	# The proportion of requests that are sent to this cluster member
	bpm.de.node.2.clusterMember.3.weight=2
	bpm.de.node.2.clusterMember.3.initialPortAssignment=
	```

4. Save the file.
5. Create new BPM profiles and nodes, federate nodes to Dmgr, create servers, add servers to corresponding Clusters and finally synchronize.

	```bash
	/opt/IBM/WebSphere/BPM85/bin/BPMConfig.sh -create -de /root/Temp/EGIS_BPMPROD_DE.properties
	```
