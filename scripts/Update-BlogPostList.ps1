<#
.SYNOPSIS
Writes the newest blog posts from an RSS feed between the markers in a README.

.EXAMPLE
./scripts/Update-BlogPostList.ps1 -Path ./README.md
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory, HelpMessage = 'README file that holds the BLOG-POST-LIST markers')]
    [ValidateScript({ Test-Path -Path $_ -PathType Leaf })]
    [string]$Path,

    [Parameter(Mandatory = $false, HelpMessage = 'RSS feed to read')]
    [uri]$Uri = 'https://www.pr0mpt.com/index.xml',

    [Parameter(Mandatory = $false, HelpMessage = 'Number of posts to list')]
    [ValidateRange(1, 10)]
    [int]$First = 5
)

$ErrorActionPreference = 'Stop'
$scriptName = [System.IO.Path]::GetFileNameWithoutExtension($MyInvocation.MyCommand.Name)

if (-not $PSBoundParameters.ContainsKey('InformationAction')) {
    $InformationPreference = 'Continue'
}
else {
    Write-Verbose "${scriptName}: -InformationAction was passed, so it decides what is shown"
}

Write-Information "${scriptName}: Reading '$Uri'"

$posts = @(Invoke-RestMethod -Uri $Uri | Select-Object -First $First)
if ($posts.Count -eq 0 -or $posts.Where({ -not $_.title -or -not $_.link }).Count -gt 0) {
    throw "${scriptName}: '$Uri' returned no usable posts, so '$Path' stays as it is"
}

$postLines = $posts | ForEach-Object -Process {
    '- [{0}]({1})' -f ($_.title -replace '([\[\]\\<>*_`])', '\$1'), $_.link
}

$readme = Get-Content -Path $Path -Raw
$markerPattern = '(?s)(?<=<!-- BLOG-POST-LIST:START -->\r?\n).*?(?=<!-- BLOG-POST-LIST:END -->)'
if ($readme -notmatch $markerPattern) {
    throw "${scriptName}: '$Path' has no BLOG-POST-LIST markers"
}

# A script block as replacement keeps a $ in a post title literal.
$updatedReadme = $readme -replace $markerPattern, { "{0}`n" -f ($postLines -join "`n") }

if ($updatedReadme -ceq $readme) {
    Write-Information "${scriptName}: '$Path' is already up to date"
}
elseif ($PSCmdlet.ShouldProcess($Path, 'Update blog post list')) {
    Set-Content -Path $Path -Value $updatedReadme -NoNewline
    Write-Information "${scriptName}: Wrote $($posts.Count) posts to '$Path'"
}
else {
    Write-Verbose "${scriptName}: '$Path' was not changed"
}
