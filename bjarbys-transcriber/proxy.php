<?php
/**
 * Same-origin proxy for the podcast feature.
 *
 * Usage: proxy.php?url=<encoded-url>
 *
 * This lets the browser fetch podcast RSS feeds and audio episodes that don't
 * send CORS headers. The transcription itself still runs locally in the browser.
 *
 * Requirements: PHP 7.4+, cURL extension enabled.
 */

// Only allow GET/HEAD.
$method = strtoupper($_SERVER['REQUEST_METHOD'] ?? 'GET');
if (!in_array($method, ['GET', 'HEAD'], true)) {
    http_response_code(405);
    exit('Method Not Allowed');
}

$target = $_GET['url'] ?? '';

if ($target === '') {
    http_response_code(400);
    exit('Missing url parameter');
}

// Allow only http/https targets.
$parsed = parse_url($target);
if (!$parsed || !isset($parsed['scheme']) || !in_array(strtolower($parsed['scheme']), ['http', 'https'], true)) {
    http_response_code(400);
    exit('Only http/https URLs are allowed');
}

// Block requests to private/loopback ranges to prevent SSRF.
$host = $parsed['host'] ?? '';
if ($host === '' || preg_match('/^(localhost|127\.|10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.)/', $host)) {
    http_response_code(403);
    exit('Private addresses are not allowed');
}

$ch = curl_init();
curl_setopt_array($ch, [
    CURLOPT_URL            => $target,
    CURLOPT_RETURNTRANSFER => true,
    CURLOPT_FOLLOWLOCATION => true,
    CURLOPT_MAXREDIRS      => 5,
    CURLOPT_TIMEOUT        => 30,
    CURLOPT_USERAGENT      => 'BjarbysTranscriber-proxy/1.0',
    CURLOPT_HEADER         => true,
    CURLOPT_NOBODY         => ($method === 'HEAD'),
    CURLOPT_SSL_VERIFYPEER => true,
    CURLOPT_SSL_VERIFYHOST => 2,
]);

$raw      = curl_exec($ch);
$status   = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
$hdrSize  = (int) curl_getinfo($ch, CURLINFO_HEADER_SIZE);
$errno    = curl_errno($ch);
$errmsg   = curl_error($ch);
curl_close($ch);

if ($errno !== 0) {
    http_response_code(502);
    exit('cURL error: ' . $errmsg);
}

$headers = substr($raw, 0, $hdrSize);
$body    = substr($raw, $hdrSize);

http_response_code($status ?: 502);

// Forward a safe allow-list of response headers.
$allowedHeaders = ['content-type', 'content-length', 'last-modified', 'etag', 'cache-control'];
foreach (explode("\r\n", $headers) as $line) {
    if (!str_contains($line, ':')) continue;
    [$name, $value] = explode(':', $line, 2);
    if (in_array(strtolower(trim($name)), $allowedHeaders, true)) {
        header(trim($name) . ':' . $value, false);
    }
}

header('Access-Control-Allow-Origin: *');

if ($method !== 'HEAD') {
    echo $body;
}
