Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName Microsoft.VisualBasic

$global:presetFile = "$PSScriptRoot\robogui_presets.json"
$global:recentFile = "$PSScriptRoot\robogui_recent.txt"
$global:lastFile   = "$PSScriptRoot\robogui_last.json"

function Load-Presets {
    if (Test-Path $presetFile) {
        $json = Get-Content $presetFile -Raw | ConvertFrom-Json
        $ht = @{}
        foreach ($p in $json.PSObject.Properties) {
            $ht[$p.Name] = $p.Value
        }
        return $ht
    } else {
        return @{}
    }
}

function Save-Presets($presets) {
    $presets | ConvertTo-Json | Set-Content $presetFile
}

function Load-Recent {
    if (Test-Path $recentFile) {
        return Get-Content $recentFile
    } else {
        return @()
    }
}

function Save-Recent($options) {
    $recent = Load-Recent
    $recent = ,$options + ($recent | Where-Object { $_ -ne $options })
    $recent = $recent | Select-Object -First 5
    $recent | Set-Content $recentFile
}

function Save-LastConfig($src, $dst, $opts) {
    $config = @{ source = $src; destination = $dst; options = $opts }
    $config | ConvertTo-Json | Set-Content $lastFile
}

function Load-LastConfig {
    if (Test-Path $lastFile) {
        return Get-Content $lastFile -Raw | ConvertFrom-Json
    }
    return $null
}

# Create Form
$form = New-Object Windows.Forms.Form
$form.Text = "RoboGUI - Robocopy Frontend"
$form.Size = New-Object Drawing.Size(700, 720)
$form.StartPosition = "CenterScreen"

# Source
$lblSrc = New-Object Windows.Forms.Label -Property @{ Text = "Source:"; Location = '10,15' }
$txtSrc = New-Object Windows.Forms.TextBox -Property @{ Location = '110,10'; Size = '450,20'; AllowDrop = $true }
$btnSrc = New-Object Windows.Forms.Button -Property @{ Text = "Browse"; Location = '570,8' }

$txtSrc.Add_DragEnter({ $_.Effect = 'Copy' })
$txtSrc.Add_DragDrop({ $txtSrc.Text = $_.Data.GetData("FileDrop")[0] })
$btnSrc.Add_Click({
    $dlg = New-Object Windows.Forms.FolderBrowserDialog
    if ($dlg.ShowDialog() -eq "OK") { $txtSrc.Text = $dlg.SelectedPath }
})

$form.Controls.AddRange(@($lblSrc, $txtSrc, $btnSrc))

# Destination
$lblDst = New-Object Windows.Forms.Label -Property @{ Text = "Destination:"; Location = '10,45' }
$txtDst = New-Object Windows.Forms.TextBox -Property @{ Location = '110,40'; Size = '450,20'; AllowDrop = $true }
$btnDst = New-Object Windows.Forms.Button -Property @{ Text = "Browse"; Location = '570,38' }

$txtDst.Add_DragEnter({ $_.Effect = 'Copy' })
$txtDst.Add_DragDrop({ $txtDst.Text = $_.Data.GetData("FileDrop")[0] })
$btnDst.Add_Click({
    $dlg = New-Object Windows.Forms.FolderBrowserDialog
    if ($dlg.ShowDialog() -eq "OK") { $txtDst.Text = $dlg.SelectedPath }
})

$form.Controls.AddRange(@($lblDst, $txtDst, $btnDst))

# Options input
$form.Controls.Add((New-Object Windows.Forms.Label -Property @{ Text = "Robocopy CLI options:"; Location = '10,75' }))
$txtOptions = New-Object Windows.Forms.TextBox -Property @{ Location = '10,95'; Size = '660,20' }
$form.Controls.Add($txtOptions)

# Dry-run checkbox
$chkDryRun = New-Object Windows.Forms.CheckBox -Property @{
    Text = "Dry Run (only show command)"
    Location = '10,120'
}
$form.Controls.Add($chkDryRun)

# Presets
$form.Controls.Add((New-Object Windows.Forms.Label -Property @{ Text = "Presets:"; Location = '10,150' }))
$cmbPresets = New-Object Windows.Forms.ComboBox -Property @{ Location = '110,145'; Size = '200,20' }
$btnSavePreset = New-Object Windows.Forms.Button -Property @{ Text = "Save Preset"; Location = '320,143' }
$btnLoadPreset = New-Object Windows.Forms.Button -Property @{ Text = "Load Preset"; Location = '420,143' }
$btnDeletePreset = New-Object Windows.Forms.Button -Property @{ Text = "Delete Preset"; Location = '520,143' }

$form.Controls.AddRange(@($cmbPresets, $btnSavePreset, $btnLoadPreset, $btnDeletePreset))

# Recent list
$form.Controls.Add((New-Object Windows.Forms.Label -Property @{ Text = "Recent CLI options:"; Location = '10,180' }))
$lstRecent = New-Object Windows.Forms.ListBox -Property @{ Location = '10,200'; Size = '660,80' }
$lstRecent.Add_SelectedIndexChanged({ if ($lstRecent.SelectedItem) { $txtOptions.Text = $lstRecent.SelectedItem } })
$form.Controls.Add($lstRecent)

# Go Button
$btnGo = New-Object Windows.Forms.Button -Property @{ Text = "Go"; Location = '570,290' }
$form.Controls.Add($btnGo)

# Output Log
$txtLog = New-Object Windows.Forms.TextBox -Property @{
    Multiline = $true; ScrollBars = "Vertical"; ReadOnly = $true
    Location = '10,325'; Size = '660,340'
}
$form.Controls.Add($txtLog)

# Event: Save Preset
$btnSavePreset.Add_Click({
    $name = [Microsoft.VisualBasic.Interaction]::InputBox("Preset name?", "Save Preset")
    if ($name) {
        $presets = Load-Presets
        $presets[$name] = @{
            source = $txtSrc.Text.Trim()
            destination = $txtDst.Text.Trim()
            options = $txtOptions.Text.Trim()
        }
        Save-Presets $presets
        $cmbPresets.Items.Clear()
        if ($presets.Keys.Count -gt 0) {
            $cmbPresets.Items.AddRange($presets.Keys)
        }
    }
})

# Event: Load Preset
$btnLoadPreset.Add_Click({
    $presets = Load-Presets
    $sel = $cmbPresets.SelectedItem
    if ($sel -and $presets.ContainsKey($sel)) {
        $txtSrc.Text = $presets[$sel].source
        $txtDst.Text = $presets[$sel].destination
        $txtOptions.Text = $presets[$sel].options
    }
})

# Event: Delete Preset
$btnDeletePreset.Add_Click({
    $sel = $cmbPresets.SelectedItem
    if ($sel) {
        $presets = Load-Presets
        $presets.Remove($sel) | Out-Null
        Save-Presets $presets
        $cmbPresets.Items.Clear()
        if ($presets.Keys.Count -gt 0) {
            $cmbPresets.Items.AddRange($presets.Keys)
        }
    }
})

# Event: Run robocopy
$btnGo.Add_Click({
    $src = $txtSrc.Text.Trim()
    $dst = $txtDst.Text.Trim()
    $opts = $txtOptions.Text.Trim()

    if (-not (Test-Path $src)) { [Windows.Forms.MessageBox]::Show("Invalid source folder"); return }
    if (-not (Test-Path $dst)) { [Windows.Forms.MessageBox]::Show("Invalid destination folder"); return }

    # Ensure /NP if not included
    $optsSplit = $opts.Split(" ")
    if ($optsSplit -notcontains "/NP") {
        $optsSplit += "/NP"
    }

    # Automatically add /TEE and log path in destination
    $logPath = Join-Path -Path $dst -ChildPath "robocopy_log.txt"
    $logArg = "/LOG+:`"$logPath`""

    if ($optsSplit -notcontains "/TEE") {
        $optsSplit += "/TEE"
    }
    if (-not ($optsSplit | Where-Object { $_ -like "/LOG*" })) {
        $optsSplit += $logArg
    }

    # Final args
    $args = @("`"$src`"", "`"$dst`"") + $optsSplit

    $cmdline = "robocopy $($args -join ' ')"

    $txtLog.Clear()
    $txtLog.AppendText("Command: $cmdline`n`n")

    Save-Recent $opts
    Save-LastConfig $src $dst $opts
    $lstRecent.Items.Clear()
    $lstRecent.Items.AddRange((Load-Recent))

    if ($chkDryRun.Checked) {
        $txtLog.AppendText("--- DRY RUN MODE ---`n")
        return
    }

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = "robocopy"
    $psi.Arguments = ($args -join " ")
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true

    $proc = [Diagnostics.Process]::Start($psi)
    while (-not $proc.StandardOutput.EndOfStream) {
        $line = $proc.StandardOutput.ReadLine()
        if ($line) { $txtLog.AppendText($line + "`n") }
    }
    $txtLog.AppendText("--- Done ---`n")
})

# Load presets and last session on startup
$presets = Load-Presets
if ($presets.Keys.Count -gt 0) {
    $cmbPresets.Items.AddRange($presets.Keys)
}
$recent = Load-Recent
if ($recent) {
    $lstRecent.Items.AddRange($recent)
}
$last = Load-LastConfig
if ($last) {
    $txtSrc.Text = $last.source
    $txtDst.Text = $last.destination
    $txtOptions.Text = $last.options
}

[void]$form.ShowDialog()

