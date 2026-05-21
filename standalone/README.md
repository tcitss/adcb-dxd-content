# Getting started with the Tridion Delivery Services

Please find below instructions on how to set up and run the service.


## Directory structure

* bin - start/stop/install scripts
* config - service configuration files
    * schemas - configuration schemas (XSD, GraphQL etc)
* custom - customer-specific JARs. You can create any number of sub-folders under here.
* lib - the service JAR. Do not place any other artifacts in this folder.
* logs - the service log files


## Start/stop the service from the command line in Windows

To start the service on Windows, run the PowerShell script `.\bin\start.ps1`.
Closing the PowerShell script window used to run the script will kill the process and hence the service.

To install the service as a Windows service, run the PowerShell script `.\bin\installService.ps1`.
This will install a new Windows service under the `TridionDeliveryServices` name, which will be automatically started.

To uninstall the Windows service, run the PowerShell script `.\bin\uninstallService.ps1`.


## Start/stop the service from the command line in Linux

To start the service in Linux, run the Bash script `./bin/start.sh`.
To stop the service in Linux, run the Bash script `./bin/stop.sh`.

Make sure the scripts are executable. Use `chmod +x start.sh` or `chmod +x stop.sh` for the respective scripts.


## Adding extensions to the service

Extensions can be added to the service under the `custom` folder (where supported).

Configurations for these extensions can be added to the service under the `config` folder.

**NOTE:** After adding extensions or configuration to the service, it must be restarted for them to be used. If you have
installed the service as a Windows Service, it will need uninstalling, then reinstalling for the new classpath to be
recognised.


## HTTPS mode in the service

The application is configured by default not to use HTTPS. Customers typically place an HTTPS load balancer in
front of their services. Alternatively, the service itself can be configured to listen to HTTPS directly. Configure the
following properties in your `application.properties` file:

```
server.ssl.enabled=true
server.ssl.protocol=<protocol - default: TLS>
server.ssl.key-alias=<key alias - default: tridion>
server.ssl.key-passwd=<key password - default: changeit>
server.ssl.key-store=<location of keystore file - default: config/keystore.jks)>
server.ssl.key-store-passwd=<keystore password - default: changeit)>
```

Refer to the Tridion documentation for configuring the key store. Refer to the Spring Boot documentation for additional
application properties: https://docs.spring.io/spring-boot/docs/current/reference/html/application-properties.html
