function New-HuduArticle {
    <#
    .SYNOPSIS
    Create a Knowledge Base Article

    .DESCRIPTION
    Uses Hudu API to create KB articles

    .PARAMETER Name
    Name of article

    .PARAMETER Content
    Article HTML contents

    .PARAMETER EnableSharing
    Create public URL for users to view without being authenticated (Hudu 2.45.1+). Use
    -EnableSharing:$false to send the field explicitly unshared. Omit to leave it off
    the payload and let Hudu apply its own default. On instances below 2.45.1 the share
    status is left unset with a warning rather than sent.

    .PARAMETER FolderId
    Associate article with folder id

    .PARAMETER CompanyId
    Associate article with company id

    .PARAMETER Slug
    Manually define slug for Article

    .EXAMPLE
    New-HuduArticle -Name "Test" -CompanyId 1 -Content '<h1>Testing</h1>' -EnableSharing -Slug 'this-is-a-test'

    .NOTES
    -EnableSharing publishes the article to a URL readable without authentication. Avoid
    setting it from bulk or migration scripts, where one wrong record is published silently;
    prefer deliberate, per-article use.

    #>
    [CmdletBinding(SupportsShouldProcess)]
    Param (
        [Parameter(Mandatory = $true)]
        [String]$Name,

        [Parameter(Mandatory = $true)]
        [String]$Content,

        [switch]$EnableSharing,

        [Alias('folder_id')]
        [Int]$FolderId = '',

        [Alias('company_id')]
        [Int]$CompanyId = '',

        [string]$Slug
    )

    $Article = [ordered]@{article = [ordered]@{} }

    $Article.article.add('name', $Name)
    $Article.article.add('content', $Content)

    if ($FolderId) {
        $Article.article.add('folder_id', $FolderId)
    }

    if ($CompanyId) {
        $Article.article.add('company_id', $CompanyId)
    }

    # ContainsKey rather than IsPresent so -EnableSharing:$false creates the article unshared
    # explicitly. Omitting the parameter leaves the field off the payload as before.
    if ($PSBoundParameters.ContainsKey('EnableSharing')) {
        # Same 2.45.1 gate as the Get-HuduArticles filter, so a self-hoster on an older
        # build gets a warning instead of a failed create. Resolved only when the parameter
        # is used; in practice the connection cmdlets have already cached it.
        [version]$script:Version = $script:Version ?? [version](((Get-HuduAppInfo).version) ?? '0.0.0')
        if ($script:Version -ge [version]'2.45.1') {
            $Article.article.add('enable_sharing', $EnableSharing.IsPresent.ToString().ToLower())
        } else {
            Write-Warning "New-HuduArticle: -EnableSharing requires Hudu 2.45.1 or above; this instance reports $script:Version. Share status not set."
        }
    }

    if ($Slug) {
        $Article.article.add('slug', $Slug)
    }

    $JSON = $Article | ConvertTo-Json -Depth 10

    if ($PSCmdlet.ShouldProcess($Name)) {
        Invoke-HuduRequest -Method post -Resource '/api/v1/articles' -Body $JSON
    }
}
