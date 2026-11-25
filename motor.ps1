param ( [string]$ruta )

$ruta = $ruta.Trim('"').Trim("'").TrimEnd('\').Trim()

if (-not (Test-Path -LiteralPath $ruta)) { return }

$item = Get-Item -LiteralPath $ruta
$esCarpeta = $item -is [System.IO.DirectoryInfo]

if ($esCarpeta) {
    $nombreOriginal = $item.Name
    $padre = $item.Parent.FullName
} else {
    $nombreOriginal = [System.IO.Path]::GetFileNameWithoutExtension($ruta)
    $extension = $item.Extension
    $padre = $item.DirectoryName
}

# Limpieza para buscar en la API
$nombreLimpio = [System.Text.RegularExpressions.Regex]::Replace($nombreOriginal, '[\(\[].*?[\)\]]', '')
$nombreLimpio = $nombreLimpio -replace '[\.\_]', ' '
$nombreLimpio = [System.Text.RegularExpressions.Regex]::Replace($nombreLimpio, '\b(720p|1080p|2160p|4k|WEBRip|BluRay|HDRip|WEB-DL|HDTV|DVDRip|x264|x265|HEVC|AAC|AC3|S\d{2}|Season).*', '', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
$nombreLimpio = [System.Text.RegularExpressions.Regex]::Replace($nombreLimpio, '\b(19|20)\d{2}\b', '')
$nombreLimpio = $nombreLimpio -replace '[\-\s]+$', ''
$nombreLimpio = $nombreLimpio.Trim()

$url = "http://www.omdbapi.com/?t=" + [Uri]::EscapeDataString($nombreLimpio) + "&apikey=trilogy"

$etiqueta = ""
try {
    $resp = Invoke-RestMethod -Uri $url -Method Get -ErrorAction Stop
    if ($resp.Response -eq 'True' -and $resp.imdbRating -and $resp.imdbRating -ne 'N/A') {
        $etiqueta = " [$($resp.imdbRating)]"
    } else {
        $etiqueta = " []" # Si no la encuentra, deja los corchetes vacíos al final
    }
} catch {
    $etiqueta = " []"
}

if ($esCarpeta) {
    $nuevoNombre = $nombreOriginal + $etiqueta
} else {
    $nuevoNombre = $nombreOriginal + $etiqueta + $extension
}

if ($nuevoNombre -ne $item.Name) {
    Rename-Item -LiteralPath $ruta -NewName $nuevoNombre
}