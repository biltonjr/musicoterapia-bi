param([string]$In, [string]$Out, [string]$Pdf)
$w = New-Object -ComObject Word.Application
$pre = $w.Documents.Count
if ($pre -eq 0) { $w.Visible = $false }
$w.DisplayAlerts = 0
try {
  $doc = $w.Documents.Open($In, $false, $false)
  # Sin colores: forzar color automatico (negro) en todos los estilos de parrafo y caracter
  foreach ($s in $doc.Styles) {
    try { if (($s.Type -eq 1 -or $s.Type -eq 2) -and $s.Font.Color -ne -16777216) { $s.Font.Color = -16777216 } } catch {}
  }
  $doc.Repaginate()
  if ($doc.TablesOfContents.Count -ge 1) { $doc.TablesOfContents.Item(1).Update() }
  $doc.Repaginate()
  if ($doc.TablesOfContents.Count -ge 1) { $doc.TablesOfContents.Item(1).UpdatePageNumbers() }
  $doc.Fields.Update() | Out-Null
  $doc.SaveAs2($Out, 16)
  if ($Pdf) { $doc.ExportAsFixedFormat($Pdf, 17) }
  "paginas: " + $doc.ComputeStatistics(2)
  "tablas: " + $doc.Tables.Count + " ; imagenes: " + $doc.InlineShapes.Count + " ; secciones: " + $doc.Sections.Count
  $doc.Close($false)
} finally {
  if ($pre -eq 0) { $w.Quit() }
  [System.Runtime.InteropServices.Marshal]::ReleaseComObject($w) | Out-Null
}
