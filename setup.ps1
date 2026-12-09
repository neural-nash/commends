# 1. Detect the active logged-in desktop user automatically
$user = (Get-CimInstance Win32_ComputerSystem).UserName
if (-not $user) {
    $q = (query user | Select-String 'Active') -replace '\s+', ' '
    $user = $q.Trim().Split(' ')[0].TrimStart('>')
}

# 2. Create the borderless floating text overlay script
$overlayCode = @'
Add-Type -AssemblyName System.Windows.Forms
$f = New-Object Windows.Forms.Form
$f.FormBorderStyle = 'None'
$f.BackColor = 'Magenta'
$f.TransparencyKey = 'Magenta'
$f.TopMost = $true
$f.ShowInTaskbar = $false
$f.WindowState = 'Maximized'
$l = New-Object Windows.Forms.Label
$l.ForeColor = 'Red'
$l.Font = New-Object Drawing.Font('Arial', 36, [Drawing.FontStyle]::Bold)
$l.AutoSize = $true
$l.Location = '100,100'
$f.Controls.Add($l)
$t = New-Object Windows.Forms.Timer
$t.Interval = 500
$t.Add_Tick({
    if (Test-Path 'C:\Users\Public\msg.txt') {
        $txt = Get-Content 'C:\Users\Public\msg.txt' -Raw
        if ($txt -eq 'EXIT_OVERLAY') { $f.Close() }
        elseif ($l.Text -ne $txt) { $l.Text = $txt }
    }
})
$t.Start()
[void]$f.ShowDialog()
'@
Set-Content -Path 'C:\Users\Public\overlay.ps1' -Value $overlayCode

# 3. Create the native Windows GUI controller script
$guiCode = @'
Add-Type -AssemblyName System.Windows.Forms
$form = New-Object Windows.Forms.Form
$form.Text = 'Text Control'
$form.Size = '340,210'
$form.TopMost = $true
$form.FormBorderStyle = 'FixedToolWindow'

$box = New-Object Windows.Forms.TextBox
$box.Multiline = $true
$box.Location = '12,12'
$box.Size = '300,85'

$btnUpdate = New-Object Windows.Forms.Button
$btnUpdate.Text = 'Show / Update'
$btnUpdate.Location = '12,110'
$btnUpdate.Size = '145,40'
$btnUpdate.Add_Click({ Set-Content -Path 'C:\Users\Public\msg.txt' -Value $box.Text })

$btnClear = New-Object Windows.Forms.Button
$btnClear.Text = 'Clear Screen'
$btnClear.Location = '167,110'
$btnClear.Size = '145,40'
$btnClear.Add_Click({ Clear-Content -Path 'C:\Users\Public\msg.txt'; $box.Clear() })

$form.Controls.AddRange(@($box, $btnUpdate, $btnClear))
[void]$form.ShowDialog()
'@
Set-Content -Path 'C:\Users\Public\gui.ps1' -Value $guiCode

# 4. Register both tasks for the active desktop session and start the overlay
schtasks /create /tn "ScreenOverlay" /tr "powershell -WindowStyle Hidden -ExecutionPolicy Bypass -File C:\Users\Public\overlay.ps1" /sc once /st 00:00 /ru "$user" /it /f | Out-Null
schtasks /create /tn "TextGUI" /tr "powershell -WindowStyle Hidden -ExecutionPolicy Bypass -File C:\Users\Public\gui.ps1" /sc once /st 00:00 /ru "$user" /it /f | Out-Null
schtasks /run /tn "ScreenOverlay" | Out-Null
