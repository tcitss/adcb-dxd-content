<#
    .SYNOPSIS
        Starts a Tridion Content Delivery service.

    .DESCRIPTION
        This script starts a Tridion Content Delivery service.

    .EXAMPLE
        start.ps1
    #>

$currentPath = Get-Location
Set-Location "$PSScriptRoot\.."
$applicationProperties = ConvertFrom-StringData (Get-Content "config\application.properties" -raw)

# Determine JVM options
$jvmOptions = @("-Xms$( $applicationProperties.'install.minHeap' )", "-Xmx$( $applicationProperties.'install.maxHeap' )")
foreach ($arg in $applicationProperties.'install.jvmargs'.Split(" ")) {
    $jvmOptions += $arg
}

# Determine command line arguments
$additionalArgs = @(' ')
foreach ($arg in $args) {
    if ($arg -imatch "^-D.+" -Or $arg -imatch "^-X.+") {
        $jvmOptions += $arg
    }
    else {
        $additionalArgs += $arg
    }
}

# Determine extension arguments from environment variable
if ((Test-Path env:EXTENSIONS) -and ($env:EXTENSIONS -ne "none")) {
    (Get-Item env:EXTENSIONS).Value.Split(" ") | ForEach-Object {
        $additionalArgs += "--extension=$_"
    }
}

# Determine JVM location
$javaPath = (Get-Item env:JAVA_HOME).Value
$java = "$javaPath\bin\java.exe"

# Determine classpath
$classpath = "config;lib;lib\*"
foreach ($folder in Get-ChildItem -path . -recurse | Where-Object { $_.PSIsContainer } | `
    Resolve-Path -relative | ForEach-Object { $_.TrimStart(".\") } | Where-Object { $_ -match 'custom*' }
) {
    $classpath = $classpath + ";$folder;$folder\*"
}

Write-Output "Starting service on host $( [system.environment]::MachineName )"

Try {
    & $java -cp $classpath $jvmOptions com.sdl.delivery.service.ServiceContainer $additionalArgs
}
Finally {
    Set-Location $currentPath
}
