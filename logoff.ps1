<#
.SYNOPSIS
  Meldet einen angegebenen Domänenbenutzer (z. B. DOMÄNE\x.xxxxx) auf allen gefundenen Rechnern ab – optional mit/ohne Server.

.DESCRIPTION
  - Auswahl des Zielbenutzers per Eingabe (Formate: DOMÄNE\sam, sam, oder UPN)
  - Auswahl der Zielrechner: Alle, nur Clients (ohne Server) oder nur Server
  - Ermittelt per "quser" sitzungsbezogene Infos (inkl. Session-ID) und führt danach "logoff <ID> /server:<Computer>" aus
  - Kein Zusatztool erforderlich (nutzt integrierte AD-/Windows-Bordmittel)
  - Erstellt CSV-Report

.VORAUSSETZUNGEN
  - Ausführung von einem Domänen-Admin/Helpdesk-Admin-Host mit RSAT (ActiveDirectory-Modul)
  - Ausreichende Rechte auf den Zielrechnern zum Verwalten von Sitzungen
  - Windows-Firewall/Netzwerk lässt die Terminaldienste/RPC-Kommunikation zu

.HINWEIS
  - Standardmäßig Dry-Run: zeigt an, was geschehen würde, ohne tatsächlich abzumelden
  - Abmelden beendet Benutzersitzungen ohne Speichern offener Dateien – vorsichtig verwenden
#>

[CmdletBinding()]
param()

# --- Funktionen ---
function Resolve-BueschelUser {
  [CmdletBinding()]
  param(
    [Parameter(Mandatory=$true)][string]$InputName
  )
  Import-Module ActiveDirectory -ErrorAction Stop
  $dom = Get-ADDomain
  $netbios = $dom.NetBIOSName
  $dnsroot = $dom.DNSRoot

  $name = $InputName.Trim()
  $sam = $null
  if ($name -match '^[^\\]+\\(.+)$') {            # DOMÄNE\sam
    $sam = $Matches[1]
  } elseif ($name -match '^(.+?)@(.+)$') {           # UPN
    $upn = $name
    $u = Get-ADUser -Filter "userPrincipalName -eq '$upn'" -Properties SamAccountName -ErrorAction Stop
    if (-not $u) { throw "Benutzer mit UPN '$upn' nicht gefunden." }
    $sam = $u.SamAccountName
  } else {                                           # nur sam
    $sam = $name
  }

  $user = Get-ADUser -Filter "sAMAccountName -eq '$sam'" -Properties DisplayName,Enabled,DistinguishedName -ErrorAction Stop
  if (-not $user) { throw "Benutzer '$name' (SAM='$sam') nicht gefunden." }

  [pscustomobject]@{
    Sam = $user.SamAccountName
    DisplayName = $user.DisplayName
    NetBIOS = $netbios
    DnsRoot = $dnsroot
    DistinguishedName = $user.DistinguishedName
  }
}

function Get-DomainComputers {
  [CmdletBinding()]
  param(
    [ValidateSet('Alle','NurClients','NurServer')]
    [string]$Modus = 'NurClients'
  )
  Import-Module ActiveDirectory -ErrorAction Stop

  $ldap = '(& (objectCategory=computer) (!(userAccountControl:1.2.840.113556.1.4.803:=2)) (operatingSystem=*Windows*))'
  $all = Get-ADComputer -LDAPFilter $ldap -Properties OperatingSystem | Select-Object Name,OperatingSystem

  $filtered = switch ($Modus) {
    'Alle'       { $all }
    'NurClients' { $all | Where-Object { $_.OperatingSystem -notlike '*Server*' } }
    'NurServer'  { $all | Where-Object { $_.OperatingSystem -like '*Server*' } }
  }
  return $filtered.Name
}

function Get-QUserSessions {
  [CmdletBinding()]
  param([Parameter(Mandatory=$true)][string]$Computer)

  # "quser" ausführen (lokal, gegen Remote-Server)
  $psi = New-Object System.Diagnostics.ProcessStartInfo
  $psi.FileName = "$env:SystemRoot\System32\quser.exe"
  $psi.Arguments = "/server:$Computer"
  $psi.RedirectStandardOutput = $true
  $psi.RedirectStandardError  = $true
  $psi.UseShellExecute = $false
  $psi.CreateNoWindow = $true
  $p = New-Object System.Diagnostics.Process
  $p.StartInfo = $psi
  [void]$p.Start()
  $stdout = $p.StandardOutput.ReadToEnd()
  $stderr = $p.StandardError.ReadToEnd()
  $null = $p.WaitForExit(10000)
  if (-not $p.HasExited) { try { $p.Kill() } catch {} ; throw "Timeout bei 'quser' auf $Computer." }
  if ($p.ExitCode -ne 0 -and -not $stdout) { throw (($stderr | Select-Object -First 1) -replace '\r?\n','').Trim() }

  # Zeilen parsen (Sprachen-unabhängig, nur Datenzeilen)
  $lines = $stdout -split "`r?`n" | Where-Object { $_ -and ($_ -notmatch 'USERNAME|BENUTZERNAME') }
  foreach ($line in $lines) {
    if ($line -match '^\s*>?\s*(?<User>\S+)\s+(?:(?<SessionName>\S+)\s+)?(?<Id>\d+)\s+(?<State>\S+)\s+(?<Idle>\S+)\s+(?<Logon>.+)$') {
      [pscustomobject]@{
        Computer = $Computer
        User     = ($matches['User'] -replace '^>','')
        Session  = $matches['SessionName']
        Id       = [int]$matches['Id']
        State    = $matches['State']
        Idle     = $matches['Idle']
        Logon    = $matches['Logon']
      }
    }
  }
}

function Invoke-RemoteLogoff {
  [CmdletBinding(SupportsShouldProcess=$true, ConfirmImpact='High')]
  param(
    [Parameter(Mandatory=$true)][string]$Computer,
    [Parameter(Mandatory=$true)][int]$SessionId
  )
  if ($PSCmdlet.ShouldProcess("$Computer / SessionId $SessionId", 'logoff')) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = "$env:SystemRoot\System32\logoff.exe"
    $psi.Arguments = "$SessionId /server:$Computer"
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError  = $true
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $p = New-Object System.Diagnostics.Process
    $p.StartInfo = $psi
    [void]$p.Start()
    $out = $p.StandardOutput.ReadToEnd()
    $err = $p.StandardError.ReadToEnd()
    $null = $p.WaitForExit(10000)
    if (-not $p.HasExited) { try { $p.Kill() } catch {} ; throw "Timeout bei 'logoff' auf $Computer (ID $SessionId)." }
    if ($p.ExitCode -ne 0 -and $err) { throw ($err -replace '\r?\n','').Trim() }
    return $true
  }
}

# --- ADMIN-HINWEIS ---
try {
  Import-Module ActiveDirectory -ErrorAction Stop
} catch {
  Write-Error "ActiveDirectory-Modul nicht gefunden. Bitte RSAT installieren (Rollen/Features)."
  exit 1
}

# --- Laufzeitinfos ---
$admin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltinRole]::Administrator)
if (-not $admin) {
  Write-Warning "Script nicht mit erhöhten Rechten gestartet. Abmeldungen könnten fehlschlagen."
}

Write-Host "=== Abmelde-Assistent: Benutzer von allen Rechnern abmelden ===" -ForegroundColor Cyan

# 1) Benutzer-Auswahl
$inputName = Read-Host "Gib den Benutzer an (DOMÄNE\\x.xxxxx ODER x.xxxxx ODER UPN)"
try {
  $user = Resolve-BueschelUser -InputName $inputName
} catch {
  Write-Error $_.Exception.Message
  exit 2
}
$targetSam = $user.Sam
$netbios   = $user.NetBIOS
$matchCandidates = @($targetSam.ToLower(), ("$netbios\$targetSam").ToLower())
$display = if ([string]::IsNullOrWhiteSpace($user.DisplayName)) { $user.DistinguishedName } else { $user.DisplayName }
Write-Host ("Zielbenutzer: {0} ({1})" -f $targetSam, $display) -ForegroundColor Yellow

# 2) Rechnerauswahl
Write-Host "Rechner-Auswahl: [1]=Alle inkl. Server, [2]=Nur Clients (ohne Server), [3]=Nur Server"
$choice = Read-Host "Bitte Zahl eingeben (Default 2)"
switch ($choice) { '1' { $mode='Alle' } '3' { $mode='NurServer' } default { $mode='NurClients' } }

$computers = Get-DomainComputers -Modus $mode
if (-not $computers -or $computers.Count -eq 0) {
  Write-Error "Keine Zielrechner gefunden. Prüfe AD-Filter/Erreichbarkeit."
  exit 3
}
Write-Host ("Gefundene Computer: {0}" -f $computers.Count)

# 3) Dry-Run?
$doDry = Read-Host "Nur anzeigen (Dry-Run) ja/nein? (Default: ja)"
$dryRun = if ($doDry -match '^(n|nein|no)$') { $false } else { $true }
if ($dryRun) { Write-Host "Dry-Run aktiv: Es wird NICHT abgemeldet." -ForegroundColor DarkYellow }

# 4) Bestätigung (bei echter Ausführung)
if (-not $dryRun) {
  $ok = Read-Host "Wirklich alle Sitzungen von '$targetSam' auf $($computers.Count) Rechnern abmelden? (ja/nein)"
  if ($ok -notmatch '^(j|ja|y|yes)$') { Write-Host "Abbruch durch Benutzer."; exit 0 }
}

# 5) Durchlauf
$log = New-Object System.Collections.Generic.List[object]
$tsStart = Get-Date
$i = 0
foreach ($cn in $computers) {
  $i++
  Write-Progress -Activity "Prüfe Sitzungen" -Status "$cn ($i/$($computers.Count))" -PercentComplete ([int](($i/$computers.Count)*100))

  if (-not (Test-Connection -ComputerName $cn -Count 1 -Quiet -ErrorAction SilentlyContinue)) {
    $log.Add([pscustomobject]@{Timestamp=Get-Date; Computer=$cn; User=$targetSam; SessionId=$null; State='N/A'; Action='Skip'; Result='Offline'})
    continue
  }

  try {
    $sessions = Get-QUserSessions -Computer $cn
    $matches = $sessions | Where-Object {
      $u = $_.User.TrimStart('>')
      $lu = $u.ToLower()
      $matchCandidates -contains $lu
    }

    if (-not $matches -or $matches.Count -eq 0) {
      $log.Add([pscustomobject]@{Timestamp=Get-Date; Computer=$cn; User=$targetSam; SessionId=$null; State='N/A'; Action='None'; Result='Keine Sitzung'})
      continue
    }

    foreach ($s in $matches) {
      if ($dryRun) {
        $log.Add([pscustomobject]@{Timestamp=Get-Date; Computer=$cn; User=$s.User; SessionId=$s.Id; State=$s.State; Action='WouldLogoff'; Result='Preview'})
      } else {
        try {
          Invoke-RemoteLogoff -Computer $cn -SessionId $s.Id -Confirm:$false | Out-Null
          $log.Add([pscustomobject]@{Timestamp=Get-Date; Computer=$cn; User=$s.User; SessionId=$s.Id; State=$s.State; Action='Logoff'; Result='OK'})
        } catch {
          $log.Add([pscustomobject]@{Timestamp=Get-Date; Computer=$cn; User=$s.User; SessionId=$s.Id; State=$s.State; Action='Logoff'; Result=("Fehler: " + $_.Exception.Message)})
        }
      }
    }
  } catch {
    $log.Add([pscustomobject]@{Timestamp=Get-Date; Computer=$cn; User=$targetSam; SessionId=$null; State='N/A'; Action='Error'; Result=("Abfragefehler: " + $_.Exception.Message)})
  }
}

# 6) Ausgabe & Report
$tsEnd = Get-Date
$report = $log | Sort-Object Computer, SessionId
$report | Format-Table -AutoSize

$fname = Join-Path -Path (Get-Location) -ChildPath ("LogoffReport_{0:yyyyMMdd_HHmmss}.csv" -f $tsEnd)
$report | Export-Csv -Path $fname -NoTypeInformation -Encoding UTF8
Write-Host ("Report gespeichert: {0}" -f $fname) -ForegroundColor Green

if (-not $dryRun) {
  Write-Host "Hinweis: Abgemeldete Benutzer können ungespeicherte Arbeit verlieren." -ForegroundColor Red
}
