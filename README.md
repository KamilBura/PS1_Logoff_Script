<!DOCTYPE html>
<html lang="de">
<meta charset="utf-8">
<title>Abmelde-Assistent (PowerShell) – Sitzungen domänenweit abmelden</title>

<!--
  README als HTML – für GitHub geeignet (keine externen Skripte, nur pures HTML).
  Zweck: Schnell reagieren, wenn z. B. im DC massenhaft Kerberos-Meldungen auftauchen (verdächtige/stuck Sessions),
  indem betroffene Benutzer gezielt von allen gefundenen Rechnern abgemeldet werden.
-->

<header>
  <h1 id="top">Abmelde-Assistent (PowerShell)</h1>
  <p><strong>Benutzersitzungen domänenweit abmelden</strong> – nützlich, wenn z. B. im Domain Controller sehr viele
    Kerberos-Meldungen oder ähnliche Anomalien auftreten und ein Benutzer sich hartnäckig an mehreren Hosts hält.</p>
</header>

<nav>
  <h2>Inhalt</h2>
  <ul>
    <li><a href="#was-ist-das">Was ist das?</a></li>
    <li><a href="#features">Features</a></li>
    <li><a href="#voraussetzungen">Voraussetzungen</a></li>
    <li><a href="#schnellstart">Schnellstart</a></li>
    <li><a href="#ablauf">Ablauf &amp; Funktionsweise</a></li>
    <li><a href="#hinweise">Hinweise &amp; Sicherheit</a></li>
    <li><a href="#troubleshooting">Troubleshooting</a></li>
    <li><a href="#script">PowerShell-Skript</a></li>
    <li><a href="#lizenz">Lizenz</a></li>
  </ul>
</nav>

<section id="was-ist-das">
  <h2>Was ist das?</h2>
  <p>Ein interaktives PowerShell-Skript, das einen angegebenen <em>Domänenbenutzer</em> (z. B. <code>DOMÄNE\sam</code>)
    auf allen gefundenen Windows-Rechnern abmeldet – optional <strong>Clients</strong>, <strong>Server</strong> oder
    <strong>alle</strong>. Ideal als schnelle Reaktion bei auffälligen Anmeldeereignissen (z. B. Kerberos-Fehlerwelle),
    um verwaiste oder problematische Sitzungen sauber zu beenden.</p>
</section>

<section id="features">
  <h2>Features</h2>
  <ul>
    <li>Auswahl Zielbenutzer per <code>DOMÄNE\sam</code>, <code>sam</code> oder <code>UPN</code></li>
    <li>Scope: Alle Hosts, nur Clients (ohne Server) oder nur Server</li>
    <li>Nutzt Bordmittel: <code>quser</code> &amp; <code>logoff</code> (keine Zusatztools)</li>
    <li><strong>Dry-Run als Default</strong>: zeigt, was passieren würde, ohne abzumelden</li>
    <li>CSV-Report mit Ergebnisübersicht je Host/Session</li>
  </ul>
</section>

<section id="voraussetzungen">
  <h2>Voraussetzungen</h2>
  <ul>
    <li>Ausführung von einem Domänen-/Helpdesk-Admin-Host mit <strong>RSAT</strong> (<code>ActiveDirectory</code>-Modul)</li>
    <li>Ausreichende Rechte auf Zielrechnern (Sitzungsverwaltung)</li>
    <li>Firewall/Netzwerk lässt Terminaldienste/RPC zu</li>
    <li>PowerShell in administrativer Sitzung empfohlen</li>
  </ul>
</section>

<section id="schnellstart">
  <h2>Schnellstart</h2>
  <ol>
    <li>PS als Admin öffnen und Skript ausführen.</li>
    <li>Benutzer angeben (z. B. <code>DOMÄNE\vorname.nachname</code> oder UPN).</li>
    <li>Rechnerauswahl wählen: <em>Alle</em>, <em>Nur Clients</em> (Default) oder <em>Nur Server</em>.</li>
    <li>Bei Dry-Run bleiben (Standard) <em>oder</em> echte Abmeldung bestätigen.</li>
    <li>Ergebnisse prüfen; CSV-Report wird im aktuellen Pfad gespeichert.</li>
  </ol>
  <blockquote>
    <strong>Tipp:</strong> Erst im Dry-Run schauen, wo Sitzungen gefunden werden, dann gezielt echte Abmeldung durchführen.
  </blockquote>
</section>

<section id="ablauf">
  <h2>Ablauf &amp; Funktionsweise</h2>
  <ul>
    <li>Benutzerauflösung über AD (<code>ActiveDirectory</code>-Modul) → SAM/NetBIOS ermitteln</li>
    <li>Rechnerliste aus dem AD (Clients/Server gefiltert)</li>
    <li>Sitzungen je Host via <code>quser /server:&lt;Computer&gt;</code> parsen</li>
    <li><em>Dry-Run:</em> geplante Aktionen anzeigen; <em>Echt:</em> <code>logoff &lt;ID&gt; /server:&lt;Computer&gt;</code></li>
    <li>CSV-Report schreiben (Host, User, SessionId, Status, Ergebnis)</li>
  </ul>
</section>

<section id="hinweise">
  <h2>Hinweise &amp; Sicherheit</h2>
  <ul>
    <li><strong>Dry-Run ist Standard</strong> – echte Abmeldung separat bestätigen.</li>
    <li>Abmelden beendet Sitzungen <em>ohne Speichern</em> offener Dateien – mit Bedacht einsetzen.</li>
    <li>Bei Kerberos-Fehlerfluten (z. B. durch alte Anmelde-Tokens, hängende Sessions) kann ein gezieltes Abmelden des
      betroffenen Kontos die Lage stabilisieren, bevor tiefer analysiert wird.</li>
  </ul>
</section>

<section id="troubleshooting">
  <h2>Troubleshooting</h2>
  <details>
    <summary><code>ActiveDirectory</code>-Modul nicht gefunden</summary>
    <p>RSAT installieren bzw. Feature aktivieren; Konsole neu starten.</p>
  </details>
  <details>
    <summary><code>Timeout bei 'quser' / 'logoff'</code></summary>
    <p>Host erreichbar? RPC/Terminaldienste erlaubt? Firewall/Netzwerkrouting prüfen.</p>
  </details>
  <details>
    <summary><em>Access denied</em> / keine Sitzungen gefunden</summary>
    <p>Ausreichende Rechte? Richtiger Benutzerstring (SAM/UPN)? Host-Scope korrekt gewählt?</p>
  </details>
</section>

<section id="script">
  <h2>PowerShell-Skript</h2>
  <p><em>Ausklappen zum Anzeigen/Kopieren.</em></p>
  <details>
    <summary><strong>anzeigen</strong></summary>
    <pre><code class="language-powershell">
&lt;# 
.SYNOPSIS
  Meldet einen angegebenen Domänenbenutzer (z. B. DOMÄNE\x.xxxxx) auf allen gefundenen Rechnern ab – optional mit/ohne Server.

.DESCRIPTION
  - Auswahl des Zielbenutzers per Eingabe (Formate: DOMÄNE\sam, sam, oder UPN)
  - Auswahl der Zielrechner: Alle, nur Clients (ohne Server) oder nur Server
  - Ermittelt per "quser" sitzungsbezogene Infos (inkl. Session-ID) und führt danach "logoff &lt;ID&gt; /server:&lt;Computer&gt;" aus
  - Kein Zusatztool erforderlich (nutzt integrierte AD-/Windows-Bordmittel)
  - Erstellt CSV-Report

.VORAUSSETZUNGEN
  - Ausführung von einem Domänen-Admin/Helpdesk-Admin-Host mit RSAT (ActiveDirectory-Modul)
  - Ausreichende Rechte auf den Zielrechnern zum Verwalten von Sitzungen
  - Windows-Firewall/Netzwerk lässt die Terminaldienste/RPC-Kommunikation zu

.HINWEIS
  - Standardmäßig Dry-Run: zeigt an, was geschehen würde, ohne tatsächlich abzumelden
  - Abmelden beendet Benutzersitzungen ohne Speichern offener Dateien – vorsichtig verwenden
#&gt;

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

  $ldap = '(&amp; (objectCategory=computer) (!(userAccountControl:1.2.840.113556.1.4.803:=2)) (operatingSystem=*Windows*))'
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
    if ($line -match '^\s*&gt;?\s*(?&lt;User&gt;\S+)\s+(?:(?&lt;SessionName&gt;\S+)\s+)?(?&lt;Id&gt;\d+)\s+(?&lt;State&gt;\S+)\s+(?&lt;Idle&gt;\S+)\s+(?&lt;Logon&gt;.+)$') {
      [pscustomobject]@{
        Computer = $Computer
        User     = ($matches['User'] -replace '^&gt;','')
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
      $u = $_.User.TrimStart('&gt;')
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

# 6) Ausgabe &amp; Report
$tsEnd = Get-Date
$report = $log | Sort-Object Computer, SessionId
$report | Format-Table -AutoSize

$fname = Join-Path -Path (Get-Location) -ChildPath ("LogoffReport_{0:yyyyMMdd_HHmmss}.csv" -f $tsEnd)
$report | Export-Csv -Path $fname -NoTypeInformation -Encoding UTF8
Write-Host ("Report gespeichert: {0}" -f $fname) -ForegroundColor Green

if (-not $dryRun) {
  Write-Host "Hinweis: Abgemeldete Benutzer können ungespeicherte Arbeit verlieren." -ForegroundColor Red
}
    </code></pre>
  </details>
</section>

<section id="lizenz">
  <h2>Lizenz</h2>
  <p>MIT (ohne Gewähr). Nutzung auf eigene Verantwortung.</p>
</section>

<p><a href="#top">Nach oben ↑</a></p>
</html>
