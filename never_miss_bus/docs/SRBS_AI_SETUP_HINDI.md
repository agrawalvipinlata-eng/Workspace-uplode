# SRBS AI secure setup

Flutter app में Gemini API key नहीं रखी गई है। App Firebase ID token के साथ `srbsAiChat` Cloud Function को request भेजता है। Provider key केवल Firebase Functions secret में रहती है।

## एक बार का setup

Project folder में जाएँ:

```bash
cd never_miss_bus/firebase
firebase login
firebase use never-miss-bus-c67b5
```

नई Gemini key को chat, GitHub या Flutter source में paste न करें। Key को Firebase secret में डालें:

```bash
firebase functions:secrets:set GEMINI_API_KEY
```

Command के prompt पर नई rotated Gemini API key paste करें। Terminal में key दिखाई नहीं देगी।

Functions install और build करें:

```bash
cd functions
npm ci
npm run build
cd ..
```

Backend और security rules deploy करें:

```bash
firebase deploy --only functions:srbsAiChat,firestore:rules,storage
```

Deploy के बाद app का default endpoint अपने-आप यह रहेगा:

```text
https://us-central1-never-miss-bus-c67b5.cloudfunctions.net/srbsAiChat
```

## Backend क्या enforce करता है

- Firebase ID token verify करता है।
- केवल active student को AI access देता है।
- Conversation ownership check करता है।
- प्रति student 30 requests/day quota रखता है।
- Duplicate message IDs को दोबारा process नहीं करता।
- Text को 4,000 characters तक सीमित करता है।
- JPEG, PNG और WebP attachment path validate करता है।
- Assistant answer Firestore conversation में Admin SDK से save करता है।
- Gemini key कभी client या APK को वापस नहीं भेजता।

## Test

Deploy के बाद student account से app खोलकर `Ask SRBS AI` में नया chat बनाएं और छोटा प्रश्न भेजें। अगर endpoint अभी deploy नहीं हुआ हो तो app backend-not-connected message दिखाएगा; deploy के बाद वही request real answer लौटाएगी।

## Key rotation

Key बदलने के लिए नई key बनाकर फिर चलाएँ:

```bash
firebase functions:secrets:set GEMINI_API_KEY
firebase deploy --only functions:srbsAiChat
```

पुरानी exposed key को Google AI Studio में revoke करें।
