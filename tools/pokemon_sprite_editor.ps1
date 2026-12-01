param(
    [string]$Pokemon
)

$ErrorActionPreference = 'Stop'
if ([System.Threading.Thread]::CurrentThread.ApartmentState -ne 'STA') {
    throw 'Start the editor with powershell.exe -STA.'
}
if ($Pokemon) {
    $Pokemon = (Resolve-Path -LiteralPath $Pokemon).Path
}
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -Path (Join-Path $PSScriptRoot 'pokemon_sprite_editor.cs') -ReferencedAssemblies System.Windows.Forms, System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
[PokemonSpriteEditor.Editor]::Run($Pokemon)
