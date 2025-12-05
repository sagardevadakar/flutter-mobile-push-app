<?php
// Load the service account JSON file
$serviceAccountPath = __DIR__ . '/service-account.json';
$serviceAccount = json_decode(file_get_contents($serviceAccountPath), true);

// 1. Get OAuth2 access token
$tokenUrl = 'https://oauth2.googleapis.com/token';
$jwtHeader = base64_encode(json_encode(['alg' => 'RS256', 'typ' => 'JWT']));
$now = time();
$jwtClaim = base64_encode(json_encode([
    'iss' => $serviceAccount['client_email'],
    'scope' => 'https://www.googleapis.com/auth/firebase.messaging',
    'aud' => $tokenUrl,
    'iat' => $now,
    'exp' => $now + 3600
]));

$unsignedToken = $jwtHeader . '.' . $jwtClaim;

openssl_sign($unsignedToken, $signature, $serviceAccount['private_key'], "SHA256");
$jwt = $unsignedToken . '.' . base64_encode($signature);

// Request OAuth token
$ch = curl_init();
curl_setopt($ch, CURLOPT_URL, $tokenUrl);
curl_setopt($ch, CURLOPT_POST, true);
curl_setopt($ch, CURLOPT_POSTFIELDS, http_build_query([
    'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
    'assertion' => $jwt
]));
curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);

$response = curl_exec($ch);
curl_close($ch);

$tokenData = json_decode($response, true);
$accessToken = $tokenData['access_token'];

// 2. Message Payload
$projectId = "epcvip-mobile-push"; // <-- Replace this

$fcmUrl = "https://fcm.googleapis.com/v1/projects/$projectId/messages:send";

$notification = [
    "message" => [
        //"token" => "d5eJcsY7TuGCmAMHxHoxt-:APA91bHzerqr84CQ7MkXCCSZDRDTXBoxi0yvxZLFCA1WeAK_RB1nKo4hfwss1ZPIOIHi1GJAeew2nVvNwPCGDykjCQ3ogPgJByWR79mKdKeyQ2yNTIalkAk",
        //"token" => "dGY_dbhmSuKctKNQqsZW_O:APA91bHRv3CAwebZjxBKsmwC2hG0effp7PAF_2Lbcdj667EYWK0L8U2133fmRr2-noCAYHLCXHcaALSWj075UIfHarNFn5kq8yNh5SxLtYhwbp10GVAHCYg",
        //"token" => "dGY_dbhmSuKctKNQqsZW_O:APA91bHRv3CAwebZjxBKsmwC2hG0effp7PAF_2Lbcdj667EYWK0L8U2133fmRr2-noCAYHLCXHcaALSWj075UIfHarNFn5kq8yNh5SxLtYhwbp10GVAHCYg",
        // iOS simulator token
        "token" => "e8iGczNqb0XNrgzWZ--qrE:APA91bFABvlX4RAGHN9WKG7LK5Zjw007V52p-gpLGR7QdWohQ85PkaXMsCo-XpDwIQkIyGw1qgUVrXBwbzma_jvdnE8iiY8XDvNsYBOPd4sGKW1PUK7X8Fw",
        // My Phone Android App FCM
        // "token" => "dVC7TOUYRL-MFP2uzhEsCl:APA91bG6n1VC1LRgRU5jo7hHY0SHa2fWY5Pb3DPOSXBgTR9iB_ttewWOWsjX5RJmHFsw0HE9w1id5rKhBDiwRENd0i5U1VGPFu9gp_7xtaWrGBzISm2E4eM",
        "notification" => [
            "title" => "iOS Exclusive Offers",
            "body"  => "IIII Tap to see your loan offer instantly."
        ],

        // Android settings
        "android" => [
            "priority" => "HIGH"
        ],

        // Data used by Flutter
        "data" => [
            "url" => "https://www.redarrowloans.com/",
            "image" => "https://picsum.photos/600"
        ]
    ]
];

// 3. Send the push request
$ch = curl_init();
curl_setopt($ch, CURLOPT_URL, $fcmUrl);
curl_setopt($ch, CURLOPT_POST, true);
curl_setopt($ch, CURLOPT_HTTPHEADER, [
    'Authorization: Bearer ' . $accessToken,
    'Content-Type: application/json'
]);
curl_setopt($ch, CURLOPT_POSTFIELDS, json_encode($notification));
curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);

$result = curl_exec($ch);
curl_close($ch);

echo $result;
