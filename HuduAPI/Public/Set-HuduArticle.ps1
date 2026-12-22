function Set-HuduArticle {
    <#
    .SYNOPSIS
    Update a Knowledge Base Article

    .DESCRIPTION
    Uses Hudu API to update KB Article

    .PARAMETER Name
    Name of the Article

    .PARAMETER Content
    Article Content

    .PARAMETER EnableSharing
    Set article to public and generate a URL (Hudu 2.45.1+). Use -EnableSharing:$false to
    turn sharing back off. Omit to leave the article's current share status unchanged.
    On instances below 2.45.1 the enable_sharing field is omitted from the request
    entirely, whatever its value, and passing the parameter warns.

    .PARAMETER FolderId
    Used to associate article with folder

    .PARAMETER CompanyId
    Used to associate article with company

    .PARAMETER ArticleId
    Id of the requested article

    .PARAMETER Slug
    Url identifier

    .EXAMPLE
    Set-HuduArticle -ArticleId 1 -Name 'Article Name' -Content '<h1>New article contents</h1>'

    .EXAMPLE
    Set-HuduArticle -ArticleId 1 -EnableSharing:$false

    .NOTES
    -EnableSharing publishes the article to a URL readable without authentication. Avoid
    setting it from bulk or migration scripts, where one wrong record is published silently;
    prefer deliberate, per-article use.

    #>
    [CmdletBinding(SupportsShouldProcess)]
    Param (
        [String]$Name,

        [String]$Content,
        [switch]$EnableSharing,

        [Alias('folder_id')]
        [Nullable[int]]$FolderId,

        [Alias('company_id')]
        [Nullable[int]]$CompanyId,

        [Alias('article_id', 'id')]
        [Parameter(Mandatory = $true)]
        [Int]$ArticleId,

        [string]$Slug
    )
    
    $Object = Get-HuduArticles -Id $ArticleId
    $Article = [ordered]@{article = $Object.article }

    if ($Name) {
        $Article.article.name = $Name
    }
    
    if ($Content) {
        $Article.article.content = $Content
    }
    
    if ($PSBoundParameters.ContainsKey('FolderId')) {
        $Article.article.folder_id = $FolderId
    }

    if ($PSBoundParameters.ContainsKey('CompanyId')) {
        $Article.article.company_id = $CompanyId
    }

    # enable_sharing is gated on the instance version, whatever its value. Below 2.45.1 the
    # field is dropped from the payload entirely, including the copy that came back from the
    # fetch above, so an older instance never receives it.
    [version]$script:Version = $script:Version ?? [version](((Get-HuduAppInfo).version) ?? '0.0.0')
    if ($script:Version -ge [version]'2.45.1') {
        # ContainsKey rather than IsPresent so -EnableSharing:$false can turn sharing off.
        # Omitting the parameter leaves whatever the fetched article already had.
        if ($PSBoundParameters.ContainsKey('EnableSharing')) {
            $Article.article.enable_sharing = $EnableSharing.IsPresent
        }
    } else {
        if ($PSBoundParameters.ContainsKey('EnableSharing')) {
            Write-Warning "Set-HuduArticle: -EnableSharing requires Hudu 2.45.1 or above; this instance reports $script:Version. Share status left unchanged."
        }
        $Article.article.PSObject.Properties.Remove('enable_sharing')
    }

    if ($Slug) {
        $Article.article.slug = $Slug
    }

    $JSON = $Article | ConvertTo-Json -Depth 10

    if ($PSCmdlet.ShouldProcess($Name)) {
        Invoke-HuduRequest -Method put -Resource "/api/v1/articles/$ArticleId" -Body $JSON
    }
}
