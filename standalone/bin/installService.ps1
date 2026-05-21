<#
    .SYNOPSIS
        Installs a Tridion Content Delivery service.

    .DESCRIPTION
        This script installs a Tridion Content Delivery service as a Windows Service.

    .EXAMPLE
        installService.ps1
    #>


# Check script is launched with Administrator permissions
$isAdministrator = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]"Administrator")
if ($isAdministrator -eq $False) {
    $Host.UI.WriteErrorLine("ERROR: Please ensure script is launched with Administrator rights")
    Exit
}

$currentPath = Get-Location

$procrun = "$PSScriptRoot\amd64\prunsrv.exe"
$logPath = "$PSScriptRoot\..\logs"

Set-Location $PSScriptRoot\..
$rootPath = Get-Location
$applicationProperties = ConvertFrom-StringData (Get-Content "config\application.properties" -raw)

# Determine JVM options
$jvmOptions = @("-Xms$( $applicationProperties.'install.minHeap' )", "-Xmx$( $applicationProperties.'install.maxHeap' )")
foreach ($arg in $applicationProperties.'install.jvmargs'.Split(" ")) {
    $jvmOptions += $arg
}

$name = $applicationProperties.'install.service'
$displayName = $applicationProperties.'install.displayName'
$description = $applicationProperties.'install.description'
$dependsOn = $applicationProperties.'install.dependsOn'
$port = $applicationProperties.'server.port'

# Determine dependent services
$dependents = @()
if ($null -ne $dependsOn) {
    foreach ($dependent in $dependsOn.Split("[#;]")) {
        $dependents += $dependent
    }
}

# Determine command line arguments
$additionalArgs = @(' ')
foreach ($arg in $args) {
    if ($arg -imatch "--DisplayName=""?(.+)""?") {
        $displayName = $Matches[1]
    }
    elseif ($arg -imatch "--Name=""?(.+)""?") {
        $name = $Matches[1]
    }
    elseif ($arg -imatch "--Description=""?(.+)""?") {
        $description = $Matches[1]
    }
    elseif ($arg -imatch "--server.port=""?[0-9]+") {
        $port=$Matches[0].split("=")[1]
    }
    elseif ($arg -imatch "--DependsOn=""?(.+)""?") {
        $dependents += $Matches[1]
    }
    elseif ($arg -imatch "^-D.+" -Or $arg -imatch "^-X.+") {
        $jvmOptions += $arg
    }
    else {
        $additionalArgs += $arg
    }
}

# Determine extension arguments from environment variable
if (Test-Path env:EXTENSIONS) {
    (Get-Item env:EXTENSIONS).Value.Split(" ") | ForEach-Object {
        $additionalArgs += "--extension=$_"
    }
}

# Determine JVM location
$jvm = "auto"
if (Test-Path env:JAVA_HOME) {
    $jvmDll = (Get-Item env:JAVA_HOME).Value + "\bin\server\jvm.dll"
    if (Test-Path -Path $jvmDll -PathType leaf) {
        $jvm = $jvmDll
    }
}

# Determine classpath
$classpath = "config;lib;lib\*"
foreach ($folder in Get-ChildItem -path . -recurse | Where-Object { $_.PSIsContainer } | `
    Resolve-Path -relative | ForEach-Object { $_.TrimStart(".\") } | Where-Object { $_ -match 'custom*' }
) {
    $classpath = $classpath + ";$folder;$folder\*"
}

# Build arguments
$arguments = @()
$arguments += "//IS//" + $name
$arguments += "--DisplayName=" + $displayName
$arguments += "--Description=" + $description
$arguments += "--Install=" + $procrun
$arguments += "--Jvm=${jvm}"
$arguments += "--Classpath=" + $classpath
$arguments += "--ServiceUser=LocalSystem"
$arguments += "--LogLevel=Info"
$arguments += "--LogPath=" + $logPath
$arguments += "--LogPrefix=" + $name
$arguments += "--LogJniMessages=0"
$arguments += "--Startup=auto"
$arguments += "--StartMode=jvm"
$arguments += "--StartPath=" + $rootPath
$arguments += "--StartClass=com.sdl.delivery.service.ServiceContainer"
$arguments += "--StartParams=start"
$arguments += "++StartParams=--server.port=" + $port
$arguments += "--StopMode=jvm"
$arguments += "--StopClass=com.sdl.delivery.service.ServiceContainer"
$arguments += "--StopParams=stop"
$arguments += $dependents | Foreach-Object{ '++DependsOn=' + $_ }
$arguments += $jvmOptions | Foreach-Object{ '++JvmOptions9=' + $_ }
foreach ($arg in $additionalArgs) {
    $arguments += "++StartParams=" + $arg
}

# Determine if service is running
function checkServiceListening {
    if (!(Get-Command Test-NetConnection -ErrorAction SilentlyContinue)) {
        Write-Debug "This operating system cannot check for running services"
        Return
    }
    # Time limit in milliseconds
    $timeLimit = $applicationProperties.'install.timeout'
    $stopwatch = New-Object System.Diagnostics.Stopwatch
    $stopwatch.Start();
    # check port is listening
    $status = Test-NetConnection -Port $port -ComputerName localhost
    while (-not($status.TcpTestSucceeded)) {
        Start-Sleep -Seconds 1
        $status = Test-NetConnection -Port $port -ComputerName localhost

        if ($stopwatch.ElapsedMilliseconds -gt $timeLimit) {
            $Host.UI.WriteErrorLine("ERROR: Unable to start service during timeframe of $timeLimit ms")
            $Host.UI.WriteErrorLine("Please check logs and configuration files.")
            $stopwatch.Stop()
            Return
        }
    }
    $stopwatch.Stop()
    Write-host "Service '$name' successfully started and listening on port $port" -ForegroundColor Green
}

Try {
    # Save service name into file
    $name | Out-File "config\serviceName.txt"

    Write-Host "Installing '$name' as Windows service..." -ForegroundColor Green
    if (Get-Service $name -ErrorAction SilentlyContinue) {
        Write-Warning "Service '$name' already exists in system."
    }
    else {
        & $procrun $arguments
        Start-Sleep -s 3

        if (Get-Service $name -ErrorAction SilentlyContinue) {
            Write-Host "Service '$name' successfully installed." -ForegroundColor Green
        }
        else {
            $Host.UI.WriteErrorLine("ERROR: Unable to create the service '" + $name + "'")
            Exit
        }
    }

    if ((Get-Service $name -ErrorAction SilentlyContinue).Status -ne "Running") {
        Write-Host "Starting service '$name'..." -ForegroundColor Green
        & sc.exe start $name
        checkServiceListening
    }
    else {
        Write-Host "Service '$name' already started." -ForegroundColor Green
    }
}
Finally {
    Set-Location $currentPath
}
