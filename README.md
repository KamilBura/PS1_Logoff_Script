<!DOCTYPE html>
<html lang="de">
<meta charset="utf-8">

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

<section id="lizenz">
  <h2>Lizenz</h2>
  <p>MIT (ohne Gewähr). Nutzung auf eigene Verantwortung.</p>
</section>

<p><a href="#top">Nach oben ↑</a></p>
</html>
