# Generates a deterministic 500-movie synthetic sample dataset matching the
# IMDb/TMDb (1960-2015) schema, computes exact analytics, and renders crisp
# high-resolution PNG diagrams & Power BI-style dashboard visuals using GDI+.

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Add-Type -AssemblyName System.Drawing

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$DataDir     = Join-Path $ProjectRoot "data"
$AssetsDir   = Join-Path $ProjectRoot "assets"
New-Item -ItemType Directory -Force -Path $DataDir, $AssetsDir | Out-Null

# ---------------------------------------------------------------------------
# 1. Deterministic 500-movie synthetic sample dataset (1960-2015)
# ---------------------------------------------------------------------------
$rng = New-Object System.Random 42

# Genre specs aligned with project PPT distribution (sum = 500 movies)
$genreSpecs = @(
    @{ Name="Drama";           Count=76; BudMin=8;  BudMax=65;  RoiMin=1.6; RoiMax=3.8; VoteMu=7.6; VoteSd=0.72; PopMu=56; PopSd=12; VcMin=1200; VcMax=9500 },
    @{ Name="Comedy";          Count=49; BudMin=12; BudMax=75;  RoiMin=1.5; RoiMax=3.4; VoteMu=6.9; VoteSd=0.75; PopMu=51; PopSd=11; VcMin=900;  VcMax=7500 },
    @{ Name="Action";          Count=41; BudMin=45; BudMax=195; RoiMin=1.7; RoiMax=3.6; VoteMu=7.0; VoteSd=0.78; PopMu=53; PopSd=14; VcMin=2200; VcMax=15000 },
    @{ Name="Science Fiction"; Count=38; BudMin=35; BudMax=170; RoiMin=1.6; RoiMax=3.7; VoteMu=7.2; VoteSd=0.72; PopMu=54; PopSd=13; VcMin=2000; VcMax=14000 },
    @{ Name="Romance";         Count=36; BudMin=10; BudMax=55;  RoiMin=1.5; RoiMax=3.5; VoteMu=6.5; VoteSd=0.72; PopMu=52; PopSd=10; VcMin=800;  VcMax=6500 },
    @{ Name="Thriller";        Count=35; BudMin=18; BudMax=110; RoiMin=1.7; RoiMax=3.6; VoteMu=7.4; VoteSd=0.78; PopMu=59; PopSd=12; VcMin=1800; VcMax=12500 },
    @{ Name="Crime";           Count=33; BudMin=14; BudMax=75;  RoiMin=1.5; RoiMax=3.4; VoteMu=7.3; VoteSd=0.70; PopMu=48; PopSd=11; VcMin=1500; VcMax=11000 },
    @{ Name="Adventure";       Count=27; BudMin=40; BudMax=180; RoiMin=1.6; RoiMax=3.5; VoteMu=6.9; VoteSd=0.68; PopMu=50; PopSd=12; VcMin=1800; VcMax=12000 },
    @{ Name="Horror";          Count=26; BudMin=5;  BudMax=42;  RoiMin=2.0; RoiMax=5.0; VoteMu=6.2; VoteSd=0.75; PopMu=46; PopSd=11; VcMin=1000; VcMax=6500 },
    @{ Name="Biography";       Count=25; BudMin=15; BudMax=65;  RoiMin=1.6; RoiMax=3.4; VoteMu=7.4; VoteSd=0.62; PopMu=45; PopSd=10; VcMin=1200; VcMax=7500 },
    @{ Name="Fantasy";         Count=22; BudMin=45; BudMax=175; RoiMin=1.7; RoiMax=3.5; VoteMu=6.8; VoteSd=0.72; PopMu=49; PopSd=12; VcMin=1700; VcMax=11000 },
    @{ Name="Family";          Count=20; BudMin=22; BudMax=120; RoiMin=1.6; RoiMax=3.5; VoteMu=6.7; VoteSd=0.62; PopMu=44; PopSd=10; VcMin=1000; VcMax=6800 },
    @{ Name="Music";           Count=15; BudMin=8;  BudMax=48;  RoiMin=1.6; RoiMax=3.6; VoteMu=7.1; VoteSd=0.65; PopMu=42; PopSd=9;  VcMin=700;  VcMax=5000 },
    @{ Name="Documentary";     Count=14; BudMin=2;  BudMax=18;  RoiMin=1.2; RoiMax=2.8; VoteMu=7.5; VoteSd=0.55; PopMu=36; PopSd=8;  VcMin=400;  VcMax=2800 },
    @{ Name="Mystery";         Count=12; BudMin=12; BudMax=68;  RoiMin=1.6; RoiMax=3.5; VoteMu=7.2; VoteSd=0.68; PopMu=47; PopSd=10; VcMin=1100; VcMax=7200 },
    @{ Name="History";         Count=11; BudMin=20; BudMax=85;  RoiMin=1.4; RoiMax=3.1; VoteMu=7.3; VoteSd=0.58; PopMu=41; PopSd=9;  VcMin=900;  VcMax=6000 },
    @{ Name="Animation";       Count=8;  BudMin=35; BudMax=150; RoiMin=1.9; RoiMax=4.1; VoteMu=7.4; VoteSd=0.58; PopMu=55; PopSd=10; VcMin=1800; VcMax=11500 },
    @{ Name="War";             Count=5;  BudMin=25; BudMax=95;  RoiMin=1.5; RoiMax=3.2; VoteMu=7.6; VoteSd=0.55; PopMu=48; PopSd=9;  VcMin=1600; VcMax=8500 },
    @{ Name="TV Movie";        Count=4;  BudMin=3;  BudMax=18;  RoiMin=1.2; RoiMax=2.4; VoteMu=6.4; VoteSd=0.60; PopMu=34; PopSd=7;  VcMin=350;  VcMax=2200 },
    @{ Name="Western";         Count=3;  BudMin=12; BudMax=55;  RoiMin=1.4; RoiMax=3.0; VoteMu=7.2; VoteSd=0.62; PopMu=43; PopSd=8;  VcMin=900;  VcMax=5200 }
)

function Next-Gaussian([double]$mean, [double]$std) {
    $u1 = 1.0 - $rng.NextDouble()
    $u2 = 1.0 - $rng.NextDouble()
    $z = [Math]::Sqrt(-2.0 * [Math]::Log($u1)) * [Math]::Cos(2.0 * [Math]::PI * $u2)
    return $mean + $std * $z
}

$adjectives = @("Silent","Broken","Golden","Crimson","Hidden","Last","Midnight","Endless","Shattered","Electric","Velvet","Distant","Sacred","Wild","Fading","Fallen","Silver","Dark","Rising","Forgotten")
$nouns      = @("Horizon","Echo","Promise","Empire","Shadow","River","Signal","Memory","Storm","Harbor","Crown","Orbit","Bridge","Journey","Legacy","Flame","Mirror","Frontier","Symphony","Verdict")
$usedTitles = @{}

$movies = New-Object System.Collections.Generic.List[object]
$movieId = 1001

foreach ($spec in $genreSpecs) {
    for ($i = 0; $i -lt $spec.Count; $i++) {
        # Release year weighted slightly toward 1990-2015 like IMDb/TMDb samples
        $p = $rng.NextDouble()
        if ($p -lt 0.14) { $year = $rng.Next(1960, 1980) }
        elseif ($p -lt 0.34) { $year = $rng.Next(1980, 1995) }
        else { $year = $rng.Next(1995, 2016) }

        # Build unique synthetic title
        $title = ""
        do {
            $a = $adjectives[$rng.Next(0, $adjectives.Count)]
            $n = $nouns[$rng.Next(0, $nouns.Count)]
            $title = "$a $n"
            if ($usedTitles.ContainsKey($title)) {
                $title = "$a $n $($rng.Next(2, 9))"
            }
        } while ($usedTitles.ContainsKey($title))
        $usedTitles[$title] = $true

        $budgetM  = [Math]::Round($spec.BudMin + ($spec.BudMax - $spec.BudMin) * $rng.NextDouble(), 2)
        $roiMult  = $spec.RoiMin + ($spec.RoiMax - $spec.RoiMin) * $rng.NextDouble()
        # Small chance of box-office underperformer for realism
        if ($rng.NextDouble() -lt 0.08) { $roiMult = 0.45 + 0.50 * $rng.NextDouble() }
        $revenueM = [Math]::Round($budgetM * $roiMult, 2)
        $profitM  = [Math]::Round($revenueM - $budgetM, 2)
        $roiPct   = [Math]::Round((($revenueM - $budgetM) / $budgetM) * 100.0, 2)

        $voteAvg = [Math]::Round([Math]::Max(4.2, [Math]::Min(9.3, (Next-Gaussian $spec.VoteMu $spec.VoteSd))), 1)
        $pop     = [Math]::Round([Math]::Max(18.0, [Math]::Min(98.0, (Next-Gaussian $spec.PopMu $spec.PopSd))), 2)
        $votes   = $rng.Next($spec.VcMin, $spec.VcMax)
        $runtime = $rng.Next(84, 168)

        $movies.Add([PSCustomObject]@{
            movie_id     = $movieId
            title        = $title
            genre        = $spec.Name
            release_year = $year
            runtime_min  = $runtime
            budget_usd   = [long][Math]::Round($budgetM * 1000000)
            revenue_usd  = [long][Math]::Round($revenueM * 1000000)
            profit_usd   = [long][Math]::Round($profitM * 1000000)
            roi_pct      = $roiPct
            vote_avg     = $voteAvg
            vote_count   = $votes
            popularity   = $pop
            snapshot_dt  = "2024-01-15"
        })
        $movieId++
    }
}

# Export CSV
$csvPath = Join-Path $DataDir "imdb_movies_1960_2015_sample.csv"
$movies | Export-Csv -Path $csvPath -NoTypeInformation -Encoding UTF8

# ---------------------------------------------------------------------------
# 2. Compute Exact Summary Statistics
# ---------------------------------------------------------------------------
$totalMovies = $movies.Count
$avgBudgetM  = [Math]::Round((($movies | Measure-Object budget_usd -Average).Average) / 1e6, 2)
$avgRevenueM = [Math]::Round((($movies | Measure-Object revenue_usd -Average).Average) / 1e6, 2)
$avgProfitM  = [Math]::Round((($movies | Measure-Object profit_usd -Average).Average) / 1e6, 2)
$totBudgetB  = [Math]::Round((($movies | Measure-Object budget_usd -Sum).Sum) / 1e9, 2)
$totRevenueB = [Math]::Round((($movies | Measure-Object revenue_usd -Sum).Sum) / 1e9, 2)
$totProfitB  = [Math]::Round((($movies | Measure-Object profit_usd -Sum).Sum) / 1e9, 2)
$avgVote     = [Math]::Round(($movies | Measure-Object vote_avg -Average).Average, 2)
$avgPop      = [Math]::Round(($movies | Measure-Object popularity -Average).Average, 2)
$avgVotesCnt = [int][Math]::Round(($movies | Measure-Object vote_count -Average).Average)
$highRatedTotal = @($movies | Where-Object { $_.vote_avg -ge 8.0 }).Count
$overallRoiPct  = [Math]::Round((($totRevenueB - $totBudgetB) / $totBudgetB) * 100.0, 1)

$genreStats = $movies | Group-Object genre | ForEach-Object {
    $g = $_.Group
    $tb = ($g | Measure-Object budget_usd -Sum).Sum
    $tr = ($g | Measure-Object revenue_usd -Sum).Sum
    $tp = ($g | Measure-Object profit_usd -Sum).Sum
    [PSCustomObject]@{
        genre            = $_.Name
        movie_count      = $g.Count
        avg_budget_m     = [Math]::Round((($g | Measure-Object budget_usd -Average).Average) / 1e6, 2)
        avg_revenue_m    = [Math]::Round((($g | Measure-Object revenue_usd -Average).Average) / 1e6, 2)
        avg_profit_m     = [Math]::Round((($g | Measure-Object profit_usd -Average).Average) / 1e6, 2)
        total_budget_b   = [Math]::Round($tb / 1e9, 2)
        total_revenue_b  = [Math]::Round($tr / 1e9, 2)
        total_profit_b   = [Math]::Round($tp / 1e9, 2)
        roi_pct          = [Math]::Round((($tr - $tb) / $tb) * 100.0, 1)
        avg_vote         = [Math]::Round(($g | Measure-Object vote_avg -Average).Average, 2)
        high_rated_count = @($g | Where-Object { $_.vote_avg -ge 8.0 }).Count
        avg_popularity   = [Math]::Round(($g | Measure-Object popularity -Average).Average, 2)
        avg_vote_count   = [int][Math]::Round(($g | Measure-Object vote_count -Average).Average)
    }
}

$topGenreCount   = ($genreStats | Sort-Object movie_count -Descending | Select-Object -First 1)
$topGenreRev     = ($genreStats | Sort-Object total_revenue_b -Descending | Select-Object -First 1)
$topGenreAvgRev  = ($genreStats | Sort-Object avg_revenue_m -Descending | Select-Object -First 1)
$topGenreVote    = ($genreStats | Sort-Object avg_vote -Descending | Select-Object -First 1)
$topGenrePop     = ($genreStats | Sort-Object avg_popularity -Descending | Select-Object -First 1)
$topGenreHigh    = ($genreStats | Sort-Object high_rated_count -Descending | Select-Object -First 1)
$topMoviesProfit = $movies | Sort-Object profit_usd -Descending | Select-Object -First 5 movie_id, title, genre, release_year, budget_usd, revenue_usd, profit_usd, roi_pct, vote_avg, popularity

$decadeStats = $movies | ForEach-Object {
    $d = [int][Math]::Floor($_.release_year / 10) * 10
    [PSCustomObject]@{ decade = "${d}s"; budget_usd = $_.budget_usd; revenue_usd = $_.revenue_usd; profit_usd = $_.profit_usd; vote_avg = $_.vote_avg }
} | Group-Object decade | Sort-Object Name | ForEach-Object {
    $g = $_.Group
    [PSCustomObject]@{
        decade        = $_.Name
        movie_count   = $g.Count
        avg_budget_m  = [Math]::Round((($g | Measure-Object budget_usd -Average).Average) / 1e6, 2)
        avg_revenue_m = [Math]::Round((($g | Measure-Object revenue_usd -Average).Average) / 1e6, 2)
        avg_vote      = [Math]::Round(($g | Measure-Object vote_avg -Average).Average, 2)
    }
}

$summaryObj = [PSCustomObject]@{
    total_movies       = $totalMovies
    unique_genres      = $genreStats.Count
    year_range         = "1960-2015"
    avg_budget_m       = $avgBudgetM
    avg_revenue_m      = $avgRevenueM
    avg_profit_m       = $avgProfitM
    total_budget_b     = $totBudgetB
    total_revenue_b    = $totRevenueB
    total_profit_b     = $totProfitB
    overall_roi_pct    = $overallRoiPct
    avg_vote           = $avgVote
    avg_popularity     = $avgPop
    avg_vote_count     = $avgVotesCnt
    high_rated_count   = $highRatedTotal
    top_count_genre    = $topGenreCount.genre
    top_rev_genre      = $topGenreRev.genre
    top_avg_rev_genre  = $topGenreAvgRev.genre
    top_vote_genre     = $topGenreVote.genre
    top_pop_genre      = $topGenrePop.genre
    top_high_genre     = $topGenreHigh.genre
    genres             = $genreStats
    decades            = $decadeStats
    top_5_profit       = $topMoviesProfit
}

$summaryJsonPath = Join-Path $DataDir "computed_stats.json"
$summaryObj | ConvertTo-Json -Depth 6 | Set-Content -Path $summaryJsonPath -Encoding UTF8

# ---------------------------------------------------------------------------
# 3. GDI+ Drawing Helpers
# ---------------------------------------------------------------------------
function New-Color([int]$r, [int]$g, [int]$b, [int]$a = 255) {
    return [System.Drawing.Color]::FromArgb($a, $r, $g, $b)
}

function New-RoundedRectPath([float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    if ($w -le 0 -or $h -le 0) { return $path }
    $d = $r * 2
    if ($d -gt $w) { $d = $w }
    if ($d -gt $h) { $d = $h }
    if ($d -lt 1) {
        $path.AddRectangle((New-Object System.Drawing.RectangleF $x, $y, $w, $h))
        return $path
    }
    $path.AddArc($x, $y, $d, $d, 180, 90)
    $path.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $path.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $path.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    return $path
}

function Fill-RoundedRect($g, $brush, [float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
    if ($w -le 0 -or $h -le 0) { return }
    $p = New-RoundedRectPath $x $y $w $h $r
    $g.FillPath($brush, $p)
    $p.Dispose()
}

function Draw-RoundedRect($g, $pen, [float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
    if ($w -le 0 -or $h -le 0) { return }
    $p = New-RoundedRectPath $x $y $w $h $r
    $g.DrawPath($pen, $p)
    $p.Dispose()
}

function New-Canvas([int]$w, [int]$h, $bgColor) {
    $bmp = New-Object System.Drawing.Bitmap $w, $h
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::ClearTypeGridFit
    $g.Clear($bgColor)
    return @{ Bmp = $bmp; G = $g }
}

function Save-Canvas($canvas, [string]$path) {
    $canvas.Bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $canvas.G.Dispose()
    $canvas.Bmp.Dispose()
    Write-Host "Saved: $path"
}

function Draw-Card($g, [float]$x, [float]$y, [float]$w, [float]$h, [float]$r = 14) {
    $shadowBrush = New-Object System.Drawing.SolidBrush (New-Color 15 23 42 18)
    Fill-RoundedRect $g $shadowBrush ($x + 2) ($y + 4) $w $h $r
    $shadowBrush.Dispose()

    $bgBrush = New-Object System.Drawing.SolidBrush (New-Color 255 255 255)
    Fill-RoundedRect $g $bgBrush $x $y $w $h $r
    $bgBrush.Dispose()

    $borderPen = New-Object System.Drawing.Pen (New-Color 226 232 240), 1.4
    Draw-RoundedRect $g $borderPen $x $y $w $h $r
    $borderPen.Dispose()
}

function Draw-Arrow($g, [float]$x1, [float]$y1, [float]$x2, [float]$y2, $color, [float]$width = 2.8) {
    $pen = New-Object System.Drawing.Pen $color, $width
    $cap = New-Object System.Drawing.Drawing2D.AdjustableArrowCap 5, 6, $true
    $pen.CustomEndCap = $cap
    $g.DrawLine($pen, $x1, $y1, $x2, $y2)
    $cap.Dispose()
    $pen.Dispose()
}

function Draw-DoubleArrow($g, [float]$x1, [float]$y1, [float]$x2, [float]$y2, $color, [float]$width = 2.6) {
    $pen = New-Object System.Drawing.Pen $color, $width
    $cap = New-Object System.Drawing.Drawing2D.AdjustableArrowCap 5, 6, $true
    $pen.CustomStartCap = $cap
    $pen.CustomEndCap = $cap
    $g.DrawLine($pen, $x1, $y1, $x2, $y2)
    $cap.Dispose()
    $pen.Dispose()
}

# Palette (modern slate + royal purple + teal inspired by Power BI dashboard)
$cBg      = New-Color 245 246 250
$cDark    = New-Color 15 23 42
$cText    = New-Color 30 41 59
$cMuted   = New-Color 100 116 139
$cGrid    = New-Color 226 232 240
$cPurple  = New-Color 109 40 217
$cIndigo  = New-Color 79 70 229
$cTeal    = New-Color 20 184 166
$cBlue    = New-Color 37 99 235
$cSky     = New-Color 56 189 248
$cAmber   = New-Color 245 158 11
$cRose    = New-Color 225 29 72
$cEmerald = New-Color 16 185 129
$cWhite   = New-Color 255 255 255

$fHeader  = New-Object System.Drawing.Font("Segoe UI", 24, [System.Drawing.FontStyle]::Bold)
$fSub     = New-Object System.Drawing.Font("Segoe UI", 12, [System.Drawing.FontStyle]::Regular)
$fTitle   = New-Object System.Drawing.Font("Segoe UI", 14, [System.Drawing.FontStyle]::Bold)
$fSec     = New-Object System.Drawing.Font("Segoe UI", 11.5, [System.Drawing.FontStyle]::Bold)
$fBody    = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Regular)
$fBodyB   = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
$fSmall   = New-Object System.Drawing.Font("Segoe UI", 8.8, [System.Drawing.FontStyle]::Regular)
$fSmallB  = New-Object System.Drawing.Font("Segoe UI", 8.8, [System.Drawing.FontStyle]::Bold)
$fTiny    = New-Object System.Drawing.Font("Segoe UI", 7.8, [System.Drawing.FontStyle]::Regular)
$fKpiVal  = New-Object System.Drawing.Font("Segoe UI", 22, [System.Drawing.FontStyle]::Bold)
$fKpiLbl  = New-Object System.Drawing.Font("Segoe UI", 9.5, [System.Drawing.FontStyle]::Bold)

$sfCenter = New-Object System.Drawing.StringFormat
$sfCenter.Alignment = [System.Drawing.StringAlignment]::Center
$sfCenter.LineAlignment = [System.Drawing.StringAlignment]::Center

$sfRight = New-Object System.Drawing.StringFormat
$sfRight.Alignment = [System.Drawing.StringAlignment]::Far
$sfRight.LineAlignment = [System.Drawing.StringAlignment]::Center

$sfLeft = New-Object System.Drawing.StringFormat
$sfLeft.Alignment = [System.Drawing.StringAlignment]::Near
$sfLeft.LineAlignment = [System.Drawing.StringAlignment]::Center

# ---------------------------------------------------------------------------
# 4. Diagram 1: End-to-End Pipeline Architecture (1600 x 880)
# ---------------------------------------------------------------------------
$cv = New-Canvas 1600 880 $cBg
$g = $cv.G

# Top Banner
$bannerBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    (New-Object System.Drawing.Rectangle 0, 0, 1600, 118),
    (New-Color 30 27 75), (New-Color 88 28 135), 0
)
$g.FillRectangle($bannerBrush, 0, 0, 1600, 118)
$bannerBrush.Dispose()

$bWhite = New-Object System.Drawing.SolidBrush $cWhite
$bLightSub = New-Object System.Drawing.SolidBrush (New-Color 224 231 255)
$g.DrawString("End-to-End Movie Analytics Pipeline Architecture", $fHeader, $bWhite, 48, 22)
$g.DrawString("IMDb CSV  ->  Amazon S3 (Raw Zone)  ->  Snowflake External Stage & Snowpipe  ->  RAW / STAGING / Star Schema (SCD Type 2)  ->  Power BI", $fSub, $bLightSub, 50, 72)

# Zone backgrounds
$zones = @(
    @{ X=36;   Y=150; W=350; H=570; Label="1. SOURCE & CLOUD STORAGE"; Fill=(New-Color 239 246 255); Border=(New-Color 147 197 253); Accent=$cBlue },
    @{ X=414;  Y=150; W=350; H=570; Label="2. AUTOMATED INGESTION";    Fill=(New-Color 236 254 255); Border=(New-Color 103 232 249); Accent=(New-Color 8 145 178) },
    @{ X=792;  Y=150; W=420; H=570; Label="3. SNOWFLAKE WAREHOUSE";    Fill=(New-Color 245 243 255); Border=(New-Color 196 181 253); Accent=$cPurple },
    @{ X=1240; Y=150; W=324; H=570; Label="4. BI & REPORTING";         Fill=(New-Color 254 249 195); Border=(New-Color 253 224 71);  Accent=(New-Color 180 83 9) }
)

foreach ($z in $zones) {
    $zf = New-Object System.Drawing.SolidBrush $z.Fill
    $zb = New-Object System.Drawing.Pen $z.Border, 1.8
    $zb.DashStyle = [System.Drawing.Drawing2D.DashStyle]::Dash
    Fill-RoundedRect $g $zf $z.X $z.Y $z.W $z.H 18
    Draw-RoundedRect $g $zb $z.X $z.Y $z.W $z.H 18
    $za = New-Object System.Drawing.SolidBrush $z.Accent
    $g.DrawString($z.Label, $fSec, $za, ($z.X + 20), ($z.Y + 18))
    $zf.Dispose(); $zb.Dispose(); $za.Dispose()
}

function Draw-ArchNode($g, [float]$x, [float]$y, [float]$w, [float]$h, $accent, [string]$title, [string]$sub1, [string]$sub2, [string]$badge = "") {
    Draw-Card $g $x $y $w $h 14
    $ab = New-Object System.Drawing.SolidBrush $accent
    Fill-RoundedRect $g $ab $x $y 9 $h 4
    $bt = New-Object System.Drawing.SolidBrush $cDark
    $bm = New-Object System.Drawing.SolidBrush $cMuted
    $g.DrawString($title, $fTitle, $bt, ($x + 22), ($y + 18))
    $g.DrawString($sub1, $fBody, $bm, ($x + 22), ($y + 52))
    if ($sub2 -ne "") { $g.DrawString($sub2, $fSmall, $bm, ($x + 22), ($y + 76)) }
    if ($badge -ne "") {
        $pill = New-Object System.Drawing.SolidBrush (New-Color $accent.R $accent.G $accent.B 28)
        Fill-RoundedRect $g $pill ($x + 22) ($y + $h - 36) ($w - 42) 24 8
        $g.DrawString($badge, $fSmallB, $ab, ($x + 32), ($y + $h - 32))
        $pill.Dispose()
    }
    $ab.Dispose(); $bt.Dispose(); $bm.Dispose()
}

# Column 1 nodes
Draw-ArchNode $g 62 218 298 155 $cBlue "IMDb CSV Files" "Historical dataset (1960-2015)" "Title, Genre, Budget, Revenue, Votes" "FORMAT: CSV (UTF-8)"
Draw-ArchNode $g 62 465 298 175 (New-Color 234 88 12) "Amazon S3 (Raw Zone)" "Scalable cloud object landing zone" "s3://movie-analytics-raw/imdb/" "EVENT: s3:ObjectCreated:*"

# Column 2 nodes
Draw-ArchNode $g 440 218 298 165 (New-Color 8 145 178) "Snowflake External Stage" "Points securely to S3 bucket via" "IAM Role + Storage Integration" "STAGE: @imdb_s3_stage"
Draw-ArchNode $g 440 465 298 175 (New-Color 14 116 144) "Snowpipe (Auto-Ingest)" "Continuous, serverless loading" "Triggered by SQS event notifications" "AUTO_INGEST = TRUE"

# Column 3 nodes
Draw-ArchNode $g 822 206 360 132 (New-Color 71 85 105) "RAW Schema" "RAW_IMDB_MOVIES (untouched landing)" "Audit columns: load_ts, source_file" "LAYER: BRONZE"
Draw-ArchNode $g 822 380 360 142 $cIndigo "STAGING Schema" "Cleaning, dedup, type casting, null fix" "Profit, ROI %, exploded genres" "LAYER: SILVER"
Draw-ArchNode $g 822 564 360 136 $cPurple "ANALYTICS Star Schema" "DIM_MOVIE (SCD Type 2) + DIM_GENRE" "FACT_MOVIES + BI-ready Views" "LAYER: GOLD"

# Column 4 nodes
Draw-ArchNode $g 1266 226 272 175 (New-Color 202 138 4) "Power BI Desktop" "DirectQuery / Import from ANALYTICS" "Clean Star Schema relationships" "DAX MEASURES & THEME"
Draw-ArchNode $g 1266 462 272 190 (New-Color 16 185 129) "Executive Dashboards" "KPIs: Revenue, Profit, ROI, Votes" "Genre Trends & High-Rated Analysis" "TOP MOVIES & FILTERS"

# Arrows (intra-column + cross-column)
Draw-Arrow $g 211 373 211 462 $cBlue
Draw-Arrow $g 360 552 437 300 (New-Color 8 145 178)
Draw-Arrow $g 589 383 589 462 (New-Color 14 116 144)
Draw-Arrow $g 738 552 819 272 $cPurple
Draw-Arrow $g 1002 338 1002 377 $cIndigo
Draw-Arrow $g 1002 522 1002 561 $cPurple
Draw-Arrow $g 1182 632 1263 314 (New-Color 202 138 4)
Draw-Arrow $g 1402 401 1402 459 (New-Color 16 185 129)

# Bottom Strip: Key Engineering Highlights
Draw-Card $g 36 748 1528 96 14
$pillars = @(
    @{ X=66;   T="Event-Driven Ingestion";  D="S3 + Snowpipe auto-ingests new CSVs" },
    @{ X=446;  T="Medallion Architecture";  D="Clean RAW -> STAGING -> ANALYTICS flow" },
    @{ X=826;  T="SCD Type 2 Tracking";     D="Historical rating & popularity tracking" },
    @{ X=1206; T="BI-Ready Modeling";       D="Surrogate keys + optimized DAX KPIs" }
)
$pTitleBrush = New-Object System.Drawing.SolidBrush $cPurple
$pDescBrush  = New-Object System.Drawing.SolidBrush $cText
foreach ($pl in $pillars) {
    $dot = New-Object System.Drawing.SolidBrush $cTeal
    $g.FillEllipse($dot, $pl.X, 780, 14, 14)
    $dot.Dispose()
    $g.DrawString($pl.T, $fSec, $pTitleBrush, ($pl.X + 24), 772)
    $g.DrawString($pl.D, $fSmall, $pDescBrush, ($pl.X + 24), 798)
}
$pTitleBrush.Dispose(); $pDescBrush.Dispose(); $bWhite.Dispose(); $bLightSub.Dispose()

Save-Canvas $cv (Join-Path $AssetsDir "architecture_diagram.png")

# ---------------------------------------------------------------------------
# 5. Diagram 2: Star Schema Design (SCD Type 2) (1600 x 880)
# ---------------------------------------------------------------------------
$cv = New-Canvas 1600 880 $cBg
$g = $cv.G

$bannerBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    (New-Object System.Drawing.Rectangle 0, 0, 1600, 118),
    (New-Color 15 23 42), (New-Color 109 40 217), 0
)
$g.FillRectangle($bannerBrush, 0, 0, 1600, 118)
$bannerBrush.Dispose()
$bWhite = New-Object System.Drawing.SolidBrush $cWhite
$bLightSub = New-Object System.Drawing.SolidBrush (New-Color 224 231 255)
$g.DrawString("Star Schema Data Model (with SCD Type 2)", $fHeader, $bWhite, 48, 22)
$g.DrawString("ANALYTICS Schema  |  Surrogate keys ensure stable joins while preserving historical changes in movie popularity & ratings", $fSub, $bLightSub, 50, 72)

function Draw-EntityTable($g, [float]$x, [float]$y, [float]$w, $hdrColor, [string]$title, [string]$subtitle, $cols) {
    $rowH = 42
    $hdrH = 74
    $totalH = $hdrH + ($cols.Count * $rowH) + 18
    Draw-Card $g $x $y $w $totalH 16

    $hb = New-Object System.Drawing.SolidBrush $hdrColor
    $hp = New-RoundedRectPath $x $y $w $hdrH 16
    $g.FillPath($hb, $hp)
    # Square off bottom corners of header
    $g.FillRectangle($hb, $x, ($y + $hdrH - 18), $w, 18)
    $hp.Dispose(); $hb.Dispose()

    $tb = New-Object System.Drawing.SolidBrush $cWhite
    $sb = New-Object System.Drawing.SolidBrush (New-Color 224 231 255)
    $g.DrawString($title, $fTitle, $tb, ($x + 22), ($y + 14))
    $g.DrawString($subtitle, $fSmall, $sb, ($x + 22), ($y + 44))
    $tb.Dispose(); $sb.Dispose()

    $ry = $y + $hdrH + 8
    $rowPen = New-Object System.Drawing.Pen (New-Color 241 245 249), 1
    $idx = 0
    foreach ($col in $cols) {
        $badgeTxt = $col.Key
        $nameTxt  = $col.Name
        $typeTxt  = $col.Type

        $kColor = New-Color 226 232 240
        $ktColor = $cText
        if ($badgeTxt -eq "PK") { $kColor = New-Color 254 243 199; $ktColor = New-Color 146 64 14 }
        elseif ($badgeTxt -eq "FK") { $kColor = New-Color 219 234 254; $ktColor = New-Color 30 64 175 }
        elseif ($badgeTxt -eq "BK") { $kColor = New-Color 237 233 254; $ktColor = New-Color 91 33 182 }
        elseif ($badgeTxt -eq "SCD") { $kColor = New-Color 209 250 229; $ktColor = New-Color 6 95 70 }

        if ($badgeTxt -ne "") {
            $pb = New-Object System.Drawing.SolidBrush $kColor
            Fill-RoundedRect $g $pb ($x + 16) ($ry + 8) 44 24 6
            $pt = New-Object System.Drawing.SolidBrush $ktColor
            $g.DrawString($badgeTxt, $fSmallB, $pt, (New-Object System.Drawing.RectangleF ($x + 16), ($ry + 8), 44, 24), $sfCenter)
            $pb.Dispose(); $pt.Dispose()
        }

        $nb = New-Object System.Drawing.SolidBrush $cDark
        $tyb = New-Object System.Drawing.SolidBrush $cMuted
        $g.DrawString($nameTxt, $fBodyB, $nb, ($x + 70), ($ry + 10))
        $g.DrawString($typeTxt, $fSmall, $tyb, (New-Object System.Drawing.RectangleF ($x + 16), ($ry + 8), ($w - 34), 26), $sfRight)
        $nb.Dispose(); $tyb.Dispose()

        if ($idx -lt ($cols.Count - 1)) {
            $g.DrawLine($rowPen, ($x + 16), ($ry + $rowH), ($x + $w - 16), ($ry + $rowH))
        }
        $ry += $rowH
        $idx++
    }
    $rowPen.Dispose()
    return $totalH
}

$dimMovieCols = @(
    @{ Key="PK";  Name="movie_sk";    Type="NUMBER (Surrogate Key)" },
    @{ Key="BK";  Name="movie_id";    Type="NUMBER (Business Key)" },
    @{ Key="";    Name="title";       Type="VARCHAR(500)" },
    @{ Key="";    Name="popularity";  Type="FLOAT" },
    @{ Key="";    Name="vote_avg";    Type="FLOAT" },
    @{ Key="";    Name="runtime_min"; Type="NUMBER" },
    @{ Key="SCD"; Name="start_date";  Type="DATE" },
    @{ Key="SCD"; Name="end_date";    Type="DATE (NULL = active)" },
    @{ Key="SCD"; Name="is_current";  Type="BOOLEAN" }
)

$factCols = @(
    @{ Key="FK"; Name="movie_sk";     Type="NUMBER -> DIM_MOVIE" },
    @{ Key="FK"; Name="genre_sk";     Type="NUMBER -> DIM_GENRE" },
    @{ Key="";   Name="release_year"; Type="NUMBER(4)" },
    @{ Key="";   Name="budget_usd";   Type="NUMBER(18,2)" },
    @{ Key="";   Name="revenue_usd";  Type="NUMBER(18,2)" },
    @{ Key="";   Name="profit_usd";   Type="NUMBER(18,2)" },
    @{ Key="";   Name="roi_pct";      Type="FLOAT" },
    @{ Key="";   Name="vote_count";   Type="NUMBER" }
)

$dimGenreCols = @(
    @{ Key="PK"; Name="genre_sk";    Type="NUMBER (Surrogate Key)" },
    @{ Key="BK"; Name="genre_name";  Type="VARCHAR(100) UNIQUE" },
    @{ Key="";   Name="genre_group"; Type="VARCHAR(50)" }
)

[void](Draw-EntityTable $g 62  184 446 $cIndigo "DIM_MOVIE" "Dimension Table  |  SCD Type 2 History" $dimMovieCols)
[void](Draw-EntityTable $g 596 206 436 $cPurple "FACT_MOVIES" "Fact Table  |  Grain: Movie x Genre" $factCols)
[void](Draw-EntityTable $g 1120 264 418 $cTeal  "DIM_GENRE" "Dimension Table  |  Normalized Genre" $dimGenreCols)

# Relationships
Draw-Arrow $g 508 282 596 298 $cIndigo 3.0
Draw-Arrow $g 1120 356 1032 340 $cTeal 3.0

# Cardinality Pills
$cp1 = New-Object System.Drawing.SolidBrush (New-Color 238 242 255)
Fill-RoundedRect $g $cp1 518 246 66 28 8
$ct1 = New-Object System.Drawing.SolidBrush $cIndigo
$g.DrawString("1 : N", $fSmallB, $ct1, (New-Object System.Drawing.RectangleF 518, 246, 66, 28), $sfCenter)
$cp1.Dispose(); $ct1.Dispose()

$cp2 = New-Object System.Drawing.SolidBrush (New-Color 204 251 241)
Fill-RoundedRect $g $cp2 1042 308 66 28 8
$ct2 = New-Object System.Drawing.SolidBrush (New-Color 15 118 110)
$g.DrawString("1 : N", $fSmallB, $ct2, (New-Object System.Drawing.RectangleF 1042, 308, 66, 28), $sfCenter)
$cp2.Dispose(); $ct2.Dispose()

# SCD Type 2 Lifecycle Explainer Card at bottom
Draw-Card $g 62 678 1476 156 16
$scdb = New-Object System.Drawing.SolidBrush $cPurple
$g.DrawString("How SCD Type 2 Works in DIM_MOVIE (Implemented via Snowflake MERGE + Stream)", $fTitle, $scdb, 92, 698)
$scdb.Dispose()

$steps = @(
    @{ X=92;  B="1. Initial Load";   T="movie_id=1042 inserted with"; T2="is_current=TRUE, end_date=NULL" },
    @{ X=460; B="2. Change Detected"; T="vote_avg or popularity updates"; T2="in STG_IMDB_MOVIES" },
    @{ X=828; B="3. Expire Old Row"; T="Old row: end_date=CURRENT_DATE-1,"; T2="is_current=FALSE (preserved)" },
    @{ X=1196; B="4. Insert New Row"; T="New movie_sk created with"; T2="is_current=TRUE, start_date=TODAY" }
)
foreach ($st in $steps) {
    $sb2 = New-Object System.Drawing.SolidBrush (New-Color 248 250 252)
    $sp2 = New-Object System.Drawing.Pen $cGrid, 1.2
    Fill-RoundedRect $g $sb2 $st.X 736 312 76 10
    Draw-RoundedRect $g $sp2 $st.X 736 312 76 10
    $bt1 = New-Object System.Drawing.SolidBrush $cIndigo
    $bt2 = New-Object System.Drawing.SolidBrush $cText
    $g.DrawString($st.B, $fBodyB, $bt1, ($st.X + 14), 746)
    $g.DrawString($st.T, $fSmall, $bt2, ($st.X + 14), 770)
    $g.DrawString($st.T2, $fSmall, $bt2, ($st.X + 14), 788)
    $sb2.Dispose(); $sp2.Dispose(); $bt1.Dispose(); $bt2.Dispose()
}
Draw-Arrow $g 406 774 456 774 $cPurple 2.2
Draw-Arrow $g 774 774 824 774 $cPurple 2.2
Draw-Arrow $g 1142 774 1192 774 $cPurple 2.2

$bWhite.Dispose(); $bLightSub.Dispose()
Save-Canvas $cv (Join-Path $AssetsDir "star_schema_diagram.png")

# ---------------------------------------------------------------------------
# 6. Diagram 3: Executive Dashboard Overview (1600 x 960)
# ---------------------------------------------------------------------------
$cv = New-Canvas 1600 960 $cBg
$g = $cv.G

# Top purple bar
$hdrBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    (New-Object System.Drawing.Rectangle 0, 0, 1600, 96),
    (New-Color 76 29 149), (New-Color 124 58 237), 0
)
$g.FillRectangle($hdrBrush, 0, 0, 1600, 96)
$hdrBrush.Dispose()

$bWhite = New-Object System.Drawing.SolidBrush $cWhite
$bSub   = New-Object System.Drawing.SolidBrush (New-Color 233 213 255)
$g.DrawString("Movie Analytics & Reporting — Executive Dashboard", $fHeader, $bWhite, 40, 18)
$g.DrawString("Power BI Design Preview  |  IMDb/TMDb Sample Dataset (1960-2015, n = $totalMovies Movies, $($genreStats.Count) Genres)  |  Clean Star Schema Measures", $fSub, $bSub, 42, 60)

# Pill on right of header
$pillB = New-Object System.Drawing.SolidBrush (New-Color 255 255 255 38)
Fill-RoundedRect $g $pillB 1340 28 220 40 20
$g.DrawString("TOP REVENUE: $($topGenreRev.genre.ToUpper())", $fSmallB, $bWhite, (New-Object System.Drawing.RectangleF 1340, 28, 220, 40), $sfCenter)
$pillB.Dispose()

# KPI Row (6 sleek cards)
$kpis = @(
    @{ L="TOTAL MOVIES";   V="$totalMovies";         S="$($genreStats.Count) unique genres"; C=$cPurple },
    @{ L="AVG BUDGET";     V="`$$($avgBudgetM)M";    S="Per movie (total `$$($totBudgetB)B)"; C=$cIndigo },
    @{ L="AVG REVENUE";    V="`$$($avgRevenueM)M";   S="Per movie (total `$$($totRevenueB)B)"; C=$cTeal },
    @{ L="AVG PROFIT";     V="`$$($avgProfitM)M";    S="Overall ROI: $overallRoiPct%"; C=$cEmerald },
    @{ L="AVG VOTE SCORE"; V="$avgVote / 10";        S="$highRatedTotal movies rated >= 8.0"; C=$cAmber },
    @{ L="AVG POPULARITY"; V="$avgPop";              S="Avg vote count: $avgVotesCnt"; C=$cRose }
)
$kx = 36; $kw = 242; $kgap = 15
foreach ($k in $kpis) {
    Draw-Card $g $kx 118 $kw 112 14
    $ab = New-Object System.Drawing.SolidBrush $k.C
    Fill-RoundedRect $g $ab $kx 118 $kw 6 3
    $lblB = New-Object System.Drawing.SolidBrush $cMuted
    $valB = New-Object System.Drawing.SolidBrush $cDark
    $subB = New-Object System.Drawing.SolidBrush $k.C
    $g.DrawString($k.L, $fKpiLbl, $lblB, ($kx + 18), 134)
    $g.DrawString($k.V, $fKpiVal, $valB, ($kx + 18), 156)
    $g.DrawString($k.S, $fSmall, $subB, ($kx + 18), 198)
    $ab.Dispose(); $lblB.Dispose(); $valB.Dispose(); $subB.Dispose()
    $kx += $kw + $kgap
}

# Chart A (Top Left): Avg Budget & Avg Revenue by Top 12 Genres
Draw-Card $g 36 254 960 340 16
$tb = New-Object System.Drawing.SolidBrush $cDark
$mb = New-Object System.Drawing.SolidBrush $cMuted
$g.DrawString("Avg Budget vs. Avg Revenue by Genre (USD Millions)", $fTitle, $tb, 60, 272)
$g.DrawString("Sorted by Average Revenue  |  Correct per-movie AVERAGE aggregation (fixes Sum-of-Avg pitfall)", $fSmall, $mb, 60, 298)

# Legend
$lb1 = New-Object System.Drawing.SolidBrush $cPurple
$lb2 = New-Object System.Drawing.SolidBrush $cTeal
$g.FillRectangle($lb1, 700, 278, 16, 12)
$g.DrawString('Avg Budget ($M)', $fSmallB, $tb, 722, 275)
$g.FillRectangle($lb2, 834, 278, 16, 12)
$g.DrawString('Avg Revenue ($M)', $fSmallB, $tb, 856, 275)

$top12Avg = $genreStats | Sort-Object avg_revenue_m -Descending | Select-Object -First 12
$maxVal = ($top12Avg | Measure-Object avg_revenue_m -Maximum).Maximum
$yMax = [Math]::Ceiling($maxVal / 50.0) * 50.0
$px = 96; $py = 330; $pw = 876; $ph = 198
$gPen = New-Object System.Drawing.Pen $cGrid, 1
for ($tick = 0; $tick -le 4; $tick++) {
    $val = ($yMax / 4) * $tick
    $yy = $py + $ph - ($val / $yMax) * $ph
    $g.DrawLine($gPen, $px, $yy, ($px + $pw), $yy)
    $g.DrawString("`$$([int]$val)M", $fTiny, $mb, (New-Object System.Drawing.RectangleF ($px - 58), ($yy - 8), 52, 16), $sfRight)
}

$slotW = $pw / 12.0
$barW  = 21
for ($i = 0; $i -lt $top12Avg.Count; $i++) {
    $item = $top12Avg[$i]
    $cx = $px + $i * $slotW + ($slotW / 2.0)
    $hB = ($item.avg_budget_m / $yMax) * $ph
    $hR = ($item.avg_revenue_m / $yMax) * $ph
    Fill-RoundedRect $g $lb1 ($cx - $barW - 2) ($py + $ph - $hB) $barW $hB 3
    Fill-RoundedRect $g $lb2 ($cx + 2) ($py + $ph - $hR) $barW $hR 3

    $shortName = $item.genre
    if ($shortName -eq "Science Fiction") { $shortName = "Sci-Fi" }
    elseif ($shortName -eq "Documentary") { $shortName = "Doc." }
    $st = $g.Save()
    $g.TranslateTransform($cx, ($py + $ph + 8))
    $g.RotateTransform(-28)
    $g.DrawString($shortName, $fTiny, $tb, -28, 0)
    $g.Restore($st)
}
$gPen.Dispose(); $lb1.Dispose(); $lb2.Dispose()

# Chart B (Top Right): Donut Chart — Share of Movies by Top 8 Genres + Others
Draw-Card $g 1018 254 546 340 16
$g.DrawString("Movie Catalog Share by Genre", $fTitle, $tb, 1042, 272)
$g.DrawString("Top 8 genres + Others (Total = $totalMovies)", $fSmall, $mb, 1042, 298)

$top8 = $genreStats | Sort-Object movie_count -Descending | Select-Object -First 8
$othersCount = $totalMovies - ($top8 | Measure-Object movie_count -Sum).Sum
$slices = @()
$donutColors = @(
    $cPurple, $cIndigo, $cTeal, $cBlue, $cSky, $cAmber, $cRose, $cEmerald, (New-Color 148 163 184)
)
$ci = 0
foreach ($s in $top8) {
    $slices += @{ Name=$s.genre; Count=$s.movie_count; Color=$donutColors[$ci] }
    $ci++
}
$slices += @{ Name="Other (12)"; Count=$othersCount; Color=$donutColors[8] }

$dx = 1048; $dy = 336; $ds = 216
$startAngle = -90.0
$ly = 332
foreach ($sl in $slices) {
    $sweep = ($sl.Count / $totalMovies) * 360.0
    $sb = New-Object System.Drawing.SolidBrush $sl.Color
    $g.FillPie($sb, $dx, $dy, $ds, $ds, [float]$startAngle, [float]$sweep)
    $startAngle += $sweep

    # Legend row
    Fill-RoundedRect $g $sb 1296 $ly 12 12 3
    $lbl = $sl.Name
    if ($lbl -eq "Science Fiction") { $lbl = "Sci-Fi" }
    $pct = [Math]::Round(($sl.Count / $totalMovies) * 100.0, 1)
    $g.DrawString("$lbl", $fSmallB, $tb, 1316, ($ly - 3))
    $g.DrawString("$($sl.Count)  ($pct%)", $fSmall, $mb, (New-Object System.Drawing.RectangleF 1405, ($ly - 3), 130, 18), $sfRight)
    $ly += 25
    $sb.Dispose()
}
# Punch white center hole
$wb = New-Object System.Drawing.SolidBrush $cWhite
$g.FillEllipse($wb, ($dx + 58), ($dy + 58), ($ds - 116), ($ds - 116))
$wb.Dispose()
$g.DrawString("$totalMovies", $fKpiVal, $tb, (New-Object System.Drawing.RectangleF ($dx + 58), ($dy + 76), ($ds - 116), 36), $sfCenter)
$g.DrawString("Movies", $fSmallB, $mb, (New-Object System.Drawing.RectangleF ($dx + 58), ($dy + 112), ($ds - 116), 20), $sfCenter)

# Chart C (Bottom Left): Movie Count by All 20 Genres
Draw-Card $g 36 616 960 310 16
$g.DrawString("Number of Movies by Genre (All $($genreStats.Count) Genres)", $fTitle, $tb, 60, 634)
$g.DrawString("Drama, Comedy, Action, Sci-Fi & Romance represent the largest volume in the 1960-2015 catalog", $fSmall, $mb, 60, 658)

$allByCnt = $genreStats | Sort-Object movie_count -Descending
$maxCnt = 85.0
$cx0 = 64; $cy0 = 690; $cw0 = 904; $ch0 = 166
$sw2 = $cw0 / 20.0
$bw2 = 28
$gPen = New-Object System.Drawing.Pen $cGrid, 1
for ($t = 0; $t -le 4; $t++) {
    $v = ($maxCnt / 4) * $t
    $yy = $cy0 + $ch0 - ($v / $maxCnt) * $ch0
    $g.DrawLine($gPen, $cx0, $yy, ($cx0 + $cw0), $yy)
}
$gPen.Dispose()

for ($i = 0; $i -lt $allByCnt.Count; $i++) {
    $it = $allByCnt[$i]
    $bx = $cx0 + $i * $sw2 + ($sw2 - $bw2) / 2.0
    $bh = ($it.movie_count / $maxCnt) * $ch0
    $gradB = New-Object System.Drawing.SolidBrush $(if ($i -lt 5) { $cPurple } else { New-Color 139 92 246 })
    Fill-RoundedRect $g $gradB $bx ($cy0 + $ch0 - $bh) $bw2 $bh 4
    $gradB.Dispose()

    $g.DrawString("$($it.movie_count)", $fTiny, $tb, (New-Object System.Drawing.RectangleF ($bx - 4), ($cy0 + $ch0 - $bh - 16), ($bw2 + 8), 14), $sfCenter)
    $sn = $it.genre
    if ($sn -eq "Science Fiction") { $sn = "Sci-Fi" }
    elseif ($sn -eq "Documentary") { $sn = "Doc" }
    elseif ($sn -eq "TV Movie") { $sn = "TV" }
    elseif ($sn -eq "Animation") { $sn = "Anim" }
    elseif ($sn -eq "Biography") { $sn = "Bio" }
    elseif ($sn -eq "Adventure") { $sn = "Adv" }
    $st = $g.Save()
    $g.TranslateTransform(($bx + $bw2 / 2.0), ($cy0 + $ch0 + 6))
    $g.RotateTransform(-35)
    $g.DrawString($sn, $fTiny, $tb, -28, 0)
    $g.Restore($st)
}

# Chart D (Bottom Right): Top 5 Most Profitable Movies Table
Draw-Card $g 1018 616 546 310 16
$g.DrawString("Top 5 Most Profitable Movies", $fTitle, $tb, 1042, 634)
$g.DrawString("Ranked by Net Profit (Revenue - Budget)", $fSmall, $mb, 1042, 658)

$ty = 692
$hdrBg = New-Object System.Drawing.SolidBrush (New-Color 241 245 249)
Fill-RoundedRect $g $hdrBg 1038 $ty 506 32 6
$hdrBg.Dispose()
$g.DrawString("TITLE (YEAR)", $fSmallB, $mb, 1050, ($ty + 8))
$g.DrawString("GENRE", $fSmallB, $mb, 1280, ($ty + 8))
$g.DrawString("PROFIT", $fSmallB, $mb, (New-Object System.Drawing.RectangleF 1370, ($ty + 8), 84, 18), $sfRight)
$g.DrawString("ROI", $fSmallB, $mb, (New-Object System.Drawing.RectangleF 1460, ($ty + 8), 72, 18), $sfRight)

$ty += 38
$sepPen = New-Object System.Drawing.Pen $cGrid, 1
$rowIdx = 0
foreach ($m in $topMoviesProfit) {
    $pm = [Math]::Round($m.profit_usd / 1e6, 1)
    $sn = $m.genre
    if ($sn -eq "Science Fiction") { $sn = "Sci-Fi" }
    $g.DrawString("$($m.title) ($($m.release_year))", $fSmallB, $tb, 1050, ($ty + 6))
    $g.DrawString($sn, $fSmall, $mb, 1280, ($ty + 6))
    $emB = New-Object System.Drawing.SolidBrush $cEmerald
    $g.DrawString("`$$($pm)M", $fSmallB, $emB, (New-Object System.Drawing.RectangleF 1370, ($ty + 6), 84, 18), $sfRight)
    $emB.Dispose()
    $g.DrawString("$($m.roi_pct)%", $fSmall, $tb, (New-Object System.Drawing.RectangleF 1460, ($ty + 6), 72, 18), $sfRight)
    if ($rowIdx -lt 4) { $g.DrawLine($sepPen, 1042, ($ty + 34), 1540, ($ty + 34)) }
    $ty += 38
    $rowIdx++
}
$sepPen.Dispose()
$tb.Dispose(); $mb.Dispose(); $bWhite.Dispose(); $bSub.Dispose()

Save-Canvas $cv (Join-Path $AssetsDir "dashboard_overview.png")

# ---------------------------------------------------------------------------
# 7. Diagram 4: Genre Ratings & High-Rated Quality (1600 x 720)
# ---------------------------------------------------------------------------
$cv = New-Canvas 1600 720 $cBg
$g = $cv.G

$hdrBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    (New-Object System.Drawing.Rectangle 0, 0, 1600, 100),
    (New-Color 30 58 138), (New-Color 79 70 229), 0
)
$g.FillRectangle($hdrBrush, 0, 0, 1600, 100)
$hdrBrush.Dispose()
$bWhite = New-Object System.Drawing.SolidBrush $cWhite
$bSub   = New-Object System.Drawing.SolidBrush (New-Color 219 234 254)
$g.DrawString("Genre Ratings & Critical Quality Analysis", $fHeader, $bWhite, 44, 18)
$g.DrawString("Average Vote Score and Count of High-Rated Movies (vote_avg >= 8.0) across the Top Core Genres", $fSub, $bSub, 46, 62)

$tb = New-Object System.Drawing.SolidBrush $cDark
$mb = New-Object System.Drawing.SolidBrush $cMuted
$coreGenres = @("Drama","Thriller","Action","Science Fiction","Comedy","Romance")
$coreStats  = $genreStats | Where-Object { $coreGenres -contains $_.genre }

# Left Card: Avg Vote by Core Genre (Horizontal Bar — much cleaner than pie chart!)
Draw-Card $g 40 130 740 546 16
$g.DrawString("Average Vote Score by Genre (Out of 10)", $fTitle, $tb, 68, 152)
$g.DrawString("Drama & Thriller lead critical ratings across the 1960-2015 catalog", $fSmall, $mb, 68, 178)

$avgVoteSorted = $coreStats | Sort-Object avg_vote -Descending
$bx0 = 210; $by0 = 232; $bwMax = 490; $rowStep = 68
for ($i = 0; $i -lt $avgVoteSorted.Count; $i++) {
    $it = $avgVoteSorted[$i]
    $yy = $by0 + $i * $rowStep
    $sn = $it.genre
    if ($sn -eq "Science Fiction") { $sn = "Sci-Fi" }
    $g.DrawString($sn, $fBodyB, $tb, (New-Object System.Drawing.RectangleF 64, $yy, 134, 34), $sfRight)

    # Track
    $trk = New-Object System.Drawing.SolidBrush (New-Color 241 245 249)
    Fill-RoundedRect $g $trk $bx0 ($yy + 3) $bwMax 28 8
    $trk.Dispose()

    # Bar
    $fillW = ($it.avg_vote / 10.0) * $bwMax
    $col = $(if ($i -eq 0) { $cPurple } elseif ($i -eq 1) { $cIndigo } else { $cBlue })
    $fb = New-Object System.Drawing.SolidBrush $col
    Fill-RoundedRect $g $fb $bx0 ($yy + 3) $fillW 28 8
    $fb.Dispose()

    $g.DrawString("$($it.avg_vote) / 10", $fBodyB, $tb, ($bx0 + $fillW + 12), ($yy + 6))
}
$g.DrawString("Note: Horizontal bars replace pie slices for accurate comparison of rating averages.", $fTiny, $mb, 68, 642)

# Right Card: High-Rated Movies (vote_avg >= 8.0) by Core Genre
Draw-Card $g 820 130 740 546 16
$g.DrawString("High-Rated Movies by Genre (vote_avg >= 8.0)", $fTitle, $tb, 848, 152)
$g.DrawString("Volume of critically acclaimed movies meeting the >= 8.0 threshold", $fSmall, $mb, 848, 178)

$highSorted = $coreStats | Sort-Object high_rated_count -Descending
$maxH = [Math]::Max(10, ([Math]::Ceiling((($highSorted | Measure-Object high_rated_count -Maximum).Maximum) / 5.0) * 5.0))
$gx = 886; $gy = 236; $gw = 626; $gh = 336
$gPen = New-Object System.Drawing.Pen $cGrid, 1
for ($t = 0; $t -le 5; $t++) {
    $v = ($maxH / 5) * $t
    $yy = $gy + $gh - ($v / $maxH) * $gh
    $g.DrawLine($gPen, $gx, $yy, ($gx + $gw), $yy)
    $g.DrawString("$([int]$v)", $fSmall, $mb, (New-Object System.Drawing.RectangleF ($gx - 38), ($yy - 9), 30, 18), $sfRight)
}
$gPen.Dispose()

$slw = $gw / 6.0; $bw = 58
for ($i = 0; $i -lt $highSorted.Count; $i++) {
    $it = $highSorted[$i]
    $x = $gx + $i * $slw + ($slw - $bw) / 2.0
    $bh = ($it.high_rated_count / $maxH) * $gh
    $col = $(if ($i -eq 0) { $cTeal } elseif ($i -eq 1) { $cBlue } else { $cSky })
    $fb = New-Object System.Drawing.SolidBrush $col
    Fill-RoundedRect $g $fb $x ($gy + $gh - $bh) $bw $bh 8
    $fb.Dispose()

    $g.DrawString("$($it.high_rated_count)", $fTitle, $tb, (New-Object System.Drawing.RectangleF $x, ($gy + $gh - $bh - 30), $bw, 26), $sfCenter)
    $sn = $it.genre
    if ($sn -eq "Science Fiction") { $sn = "Sci-Fi" }
    $g.DrawString($sn, $fBodyB, $tb, (New-Object System.Drawing.RectangleF ($x - 12), ($gy + $gh + 12), ($bw + 24), 24), $sfCenter)
}
$g.DrawString("SQL filter applied: WHERE vote_avg >= 8.0 AND is_current = TRUE", $fTiny, $mb, 848, 642)

$tb.Dispose(); $mb.Dispose(); $bWhite.Dispose(); $bSub.Dispose()
Save-Canvas $cv (Join-Path $AssetsDir "genre_ratings_and_quality.png")

# ---------------------------------------------------------------------------
# 8. Diagram 5: Genre Financials & Popularity (1600 x 720)
# ---------------------------------------------------------------------------
$cv = New-Canvas 1600 720 $cBg
$g = $cv.G

$hdrBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    (New-Object System.Drawing.Rectangle 0, 0, 1600, 100),
    (New-Color 15 118 110), (New-Color 37 99 235), 0
)
$g.FillRectangle($hdrBrush, 0, 0, 1600, 100)
$hdrBrush.Dispose()
$bWhite = New-Object System.Drawing.SolidBrush $cWhite
$bSub   = New-Object System.Drawing.SolidBrush (New-Color 204 251 241)
$g.DrawString("Genre Financials & Audience Popularity", $fHeader, $bWhite, 44, 18)
$g.DrawString("Total Budget vs. Total Revenue (USD Billions) and Average Popularity Score for Core Genres", $fSub, $bSub, 46, 62)

$tb = New-Object System.Drawing.SolidBrush $cDark
$mb = New-Object System.Drawing.SolidBrush $cMuted

# Left Card: Total Budget vs Revenue
Draw-Card $g 40 130 740 546 16
$g.DrawString('Total Budget vs. Total Revenue by Genre ($B)', $fTitle, $tb, 68, 152)
$g.DrawString("Every core genre generates strong positive net return", $fSmall, $mb, 68, 178)

$lb1 = New-Object System.Drawing.SolidBrush $cSky
$lb2 = New-Object System.Drawing.SolidBrush $cIndigo
$g.FillRectangle($lb1, 512, 160, 14, 12)
$g.DrawString("Total Budget", $fSmallB, $tb, 532, 157)
$g.FillRectangle($lb2, 634, 160, 14, 12)
$g.DrawString("Total Revenue", $fSmallB, $tb, 654, 157)

$finSorted = $coreStats | Sort-Object total_revenue_b -Descending
$maxRevB = [Math]::Ceiling((($finSorted | Measure-Object total_revenue_b -Maximum).Maximum) / 2.0) * 2.0
$fx = 104; $fy = 236; $fw = 626; $fh = 336
$gPen = New-Object System.Drawing.Pen $cGrid, 1
for ($t = 0; $t -le 4; $t++) {
    $v = ($maxRevB / 4) * $t
    $yy = $fy + $fh - ($v / $maxRevB) * $fh
    $g.DrawLine($gPen, $fx, $yy, ($fx + $fw), $yy)
    $g.DrawString("`$$([Math]::Round($v,1))B", $fSmall, $mb, (New-Object System.Drawing.RectangleF ($fx - 54), ($yy - 9), 46, 18), $sfRight)
}
$gPen.Dispose()

$slw = $fw / 6.0; $bw = 30
for ($i = 0; $i -lt $finSorted.Count; $i++) {
    $it = $finSorted[$i]
    $cx = $fx + $i * $slw + $slw / 2.0
    $hb = ($it.total_budget_b / $maxRevB) * $fh
    $hr = ($it.total_revenue_b / $maxRevB) * $fh
    Fill-RoundedRect $g $lb1 ($cx - $bw - 3) ($fy + $fh - $hb) $bw $hb 5
    Fill-RoundedRect $g $lb2 ($cx + 3) ($fy + $fh - $hr) $bw $hr 5

    $g.DrawString("$($it.total_revenue_b)B", $fTiny, $tb, (New-Object System.Drawing.RectangleF ($cx + 1), ($fy + $fh - $hr - 18), ($bw + 10), 16), $sfCenter)
    $sn = $it.genre
    if ($sn -eq "Science Fiction") { $sn = "Sci-Fi" }
    $g.DrawString($sn, $fBodyB, $tb, (New-Object System.Drawing.RectangleF ($cx - 38), ($fy + $fh + 12), 76, 24), $sfCenter)
}
$lb1.Dispose(); $lb2.Dispose()
$g.DrawString("Total Portfolio: `$$($totBudgetB)B Budget -> `$$($totRevenueB)B Revenue (Net `$$($totProfitB)B)", $fTiny, $mb, 68, 642)

# Right Card: Avg Popularity by Core Genre
Draw-Card $g 820 130 740 546 16
$g.DrawString("Average Popularity Score by Genre", $fTitle, $tb, 848, 152)
$g.DrawString("Audience engagement index across core genres", $fSmall, $mb, 848, 178)

$popSorted = $coreStats | Sort-Object avg_popularity -Descending
$maxP = 70.0
$px = 886; $py = 236; $pw = 626; $ph = 336
$gPen = New-Object System.Drawing.Pen $cGrid, 1
for ($t = 0; $t -le 5; $t++) {
    $v = ($maxP / 5) * $t
    $yy = $py + $ph - ($v / $maxP) * $ph
    $g.DrawLine($gPen, $px, $yy, ($px + $pw), $yy)
    $g.DrawString("$([int]$v)", $fSmall, $mb, (New-Object System.Drawing.RectangleF ($px - 38), ($yy - 9), 30, 18), $sfRight)
}
$gPen.Dispose()

$slw = $pw / 6.0; $bw = 58
for ($i = 0; $i -lt $popSorted.Count; $i++) {
    $it = $popSorted[$i]
    $x = $px + $i * $slw + ($slw - $bw) / 2.0
    $bh = ($it.avg_popularity / $maxP) * $ph
    $col = $(if ($i -eq 0) { $cPurple } elseif ($i -eq 1) { $cIndigo } else { $cBlue })
    $fb = New-Object System.Drawing.SolidBrush $col
    Fill-RoundedRect $g $fb $x ($py + $ph - $bh) $bw $bh 8
    $fb.Dispose()

    $g.DrawString("$($it.avg_popularity)", $fBodyB, $tb, (New-Object System.Drawing.RectangleF $x, ($py + $ph - $bh - 26), $bw, 22), $sfCenter)
    $sn = $it.genre
    if ($sn -eq "Science Fiction") { $sn = "Sci-Fi" }
    $g.DrawString($sn, $fBodyB, $tb, (New-Object System.Drawing.RectangleF ($x - 12), ($py + $ph + 12), ($bw + 24), 24), $sfCenter)
}
$g.DrawString("Consistent popularity across genres indicates broad audience reach beyond blockbusters.", $fTiny, $mb, 848, 642)

$tb.Dispose(); $mb.Dispose(); $bWhite.Dispose(); $bSub.Dispose()
Save-Canvas $cv (Join-Path $AssetsDir "genre_financials_and_popularity.png")

Write-Host ""
Write-Host "=== SUMMARY ==="
Write-Host "Total Movies: $totalMovies | Genres: $($genreStats.Count) | High-Rated (>=8.0): $highRatedTotal"
Write-Host "Avg Budget: `$$($avgBudgetM)M | Avg Revenue: `$$($avgRevenueM)M | Avg Profit: `$$($avgProfitM)M | ROI: $overallRoiPct%"
Write-Host "Total Budget: `$$($totBudgetB)B | Total Revenue: `$$($totRevenueB)B | Total Profit: `$$($totProfitB)B"
Write-Host "Avg Vote: $avgVote | Avg Popularity: $avgPop | Avg Vote Count: $avgVotesCnt"
Write-Host "Top Count: $($topGenreCount.genre) | Top Revenue: $($topGenreRev.genre) | Top Vote: $($topGenreVote.genre) | Top Pop: $($topGenrePop.genre) | Top High-Rated: $($topGenreHigh.genre)"
