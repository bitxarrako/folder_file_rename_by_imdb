param (
    [Parameter(Mandatory = $true)]
    [string]$ruta
)

$ruta = $ruta.Trim('"').Trim("'").TrimEnd('\').Trim()

if (-not (Test-Path -LiteralPath $ruta)) { return }

$item = Get-Item -LiteralPath $ruta
$esCarpeta = $item -is [System.IO.DirectoryInfo]

if ($esCarpeta) {
    $nombreOriginal = $item.Name
    $extension = ""
} else {
    $nombreOriginal = [System.IO.Path]::GetFileNameWithoutExtension($ruta)
    $extension = $item.Extension
}

# 1. Extraer título limpio y año (opcional) para buscar en OMDb
$anio = ""
$matchAnio = [System.Text.RegularExpressions.Regex]::Match($nombreOriginal, '\b((?:19|20)\d{2})\b')
if ($matchAnio.Success) {
    $anio = $matchAnio.Groups[1].Value
}

$nombreLimpio = [System.Text.RegularExpressions.Regex]::Replace($nombreOriginal, '[\(\[].*?[\)\]]', ' ')
$nombreLimpio = $nombreLimpio -replace '[\._]', ' '
$nombreLimpio = [System.Text.RegularExpressions.Regex]::Replace(
    $nombreLimpio,
    '\b(S\d{1,2}(?:E\d{1,2}(?:-E?\d{1,2})?)?|\d{1,2}x\d{1,2}|Season\s*\d+|Temporada\s*\d+|720p|1080p|2160p|4k|8k|WEBRip|BluRay|BDRip|HDRip|WEB-DL|WEBDL|HDTV|DVDRip|x264|x265|H\.?264|H\.?265|HEVC|AVC|AAC|AC3|DTS|TrueHD|Atmos|REMUX|PROPER|REPACK|INTERNAL)\b.*',
    '',
    [System.Text.RegularExpressions.RegexOptions]::IgnoreCase
)
$nombreLimpio = [System.Text.RegularExpressions.Regex]::Replace($nombreLimpio, '\b(?:19|20)\d{2}\b', '')
$nombreLimpio = $nombreLimpio -replace '[\-\–\—\s]+$', ''
$nombreLimpio = ($nombreLimpio -replace '\s{2,}', ' ').Trim()

if ([string]::IsNullOrWhiteSpace($nombreLimpio)) {
    $nombreLimpio = $nombreOriginal.Trim()
}

# 2. Consultar OMDb (primero con año si existe; si falla, sin año)
$nota = ""
$urls = @()
if ($anio -ne "") {
    $urls += "http://www.omdbapi.com/?t=" + [Uri]::EscapeDataString($nombreLimpio) + "&y=" + $anio + "&apikey=trilogy"
}
$urls += "http://www.omdbapi.com/?t=" + [Uri]::EscapeDataString($nombreLimpio) + "&apikey=trilogy"

foreach ($url in $urls) {
    try {
        $resp = Invoke-RestMethod -Uri $url -Method Get -TimeoutSec 10 -ErrorAction Stop
        if ($resp.Response -eq 'True' -and -not [string]::IsNullOrWhiteSpace($resp.imdbRating) -and $resp.imdbRating -ne 'N/A') {
            $nota = $resp.imdbRating.Trim()
            break
        }
    } catch {
        # Continúa al siguiente intento o cae en vacío
    }
}

$etiqueta = if ($nota -ne "") { "[$nota]" } else { "[]" }

# 3. Insertar [$nota] tras la fecha y/o temporada/episodio; si no hay, tras el nombre
$patronMarcador = '\b(?:S\d{1,2}(?:E\d{1,2}(?:-E?\d{1,2})?)?|\d{1,2}x\d{1,2}|Season\s*\d+|Temporada\s*\d+|(?:19|20)\d{2})\b'
$marcadores = [System.Text.RegularExpressions.Regex]::Matches($nombreOriginal, $patronMarcador, [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)

if ($marcadores.Count -gt 0) {
    $ultimo = $marcadores[$marcadores.Count - 1]
    $posInsercion = $ultimo.Index + $ultimo.Length
    $antes = $nombreOriginal.Substring(0, $posInsercion)
    $despues = $nombreOriginal.Substring($posInsercion)
    $cuerpoNuevo = ($antes.TrimEnd() + " " + $etiqueta + " " + $despues.TrimStart()).Trim()
} else {
    $cuerpoNuevo = $nombreOriginal.TrimEnd() + " " + $etiqueta
}

# Limpiar dobles espacios resultantes y evitar duplicar corchetes si ya existían
$cuerpoNuevo = ($cuerpoNuevo -replace '\s{2,}', ' ').Trim()
$nuevoNombre = $cuerpoNuevo + $extension

if ($nuevoNombre -ne $item.Name) {
    Rename-Item -LiteralPath $ruta -NewName $nuevoNombre
}
