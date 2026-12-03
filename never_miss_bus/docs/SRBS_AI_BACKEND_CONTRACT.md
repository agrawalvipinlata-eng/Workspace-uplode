# SRBS AI backend contract

The Flutter app never contains a provider API key. It sends the signed-in student's Firebase ID token to `SRBS_AI_ENDPOINT`.

## Request

`POST /v1/srbs-ai/chat`

```json
{
  "conversationId": "firestore-thread-id",
  "messageId": "student-message-id",
  "question": "Explain photosynthesis",
  "language": "en",
  "role": "student",
  "image": {
    "name": "homework.jpg",
    "contentType": "image/jpeg",
    "storagePath": "aiAttachments/uid/thread/file.jpg",
    "downloadUrl": "https://..."
  },
  "storageMode": "managed-backend",
  "retentionDays": 7
}
```

The backend must verify `Authorization: Bearer <Firebase ID token>` with Firebase Admin SDK. It must reject a missing token, inactive account, non-student role, a conversation owned by another UID, oversized text, unsupported image type, and a request whose `messageId` has already been processed.

## Response

Successful response:

```json
{
  "answer": "Photosynthesis is ...",
  "remainingToday": 29,
  "usage": {
    "inputTokens": 420,
    "outputTokens": 180,
    "estimatedCostUsd": 0.0004
  }
}
```

Quota response uses HTTP `429`:

```json
{
  "code": "DAILY_LIMIT",
  "message": "Today’s AI limit has been reached. Please try again tomorrow.",
  "remainingToday": 0
}
```

## Recommended controls for 400–500 students

- Start with 30 requests per student per day, 4,000 characters per request, one image up to 8 MB, and a 35-second request timeout.
- Enforce quota and estimated provider cost on the backend, not in Flutter. The client limit is only a usability guard.
- Store a daily counter at `aiUsage/{uid}/days/{yyyy-mm-dd}` using a Firestore transaction. Reject before calling the provider when the request or estimated cost budget is exceeded.
- Add a global school budget document such as `config/aiBudget` with monthly USD cap, request cap, and `enabled` flag. Reject new requests when the cap is reached.
- Rate-limit by UID and IP, for example 5 requests per minute and 30 requests per day per student. Use an idempotency key of `uid + messageId`.
- Use a cheap/fast model for normal doubts, a vision-capable route only when an image is attached, and keep output capped to a short educational explanation.
- Keep raw uploaded images for 24 hours by default, then delete them with a scheduled job. Keep chat text only for the school's chosen retention period.
- Treat `expiresAt` as a cleanup signal, not as a security control. Archive older conversations to the school's separate Postgres/R2 layer if long-term history is required, then recursively delete the Firestore thread/messages and Storage object.
- Never put the provider key, Firebase Admin credential, or quota secret in the APK or Firestore client-readable documents.
- Record only operational usage metadata for admins: UID, date, request count, token totals, estimated cost, latency, model route, and error code. Do not expose another student's messages.

## Backend processing order

1. Verify Firebase token and role.
2. Validate request size, content type, conversation ownership and idempotency key.
3. Reserve quota/cost atomically.
4. Load the last 12 messages from the same conversation and apply the school safety prompt.
5. Fetch the image through a trusted server-side Firebase credential only when present.
6. Call the provider with the provider key held in a server secret.
7. Write the assistant message with Admin SDK to the student's conversation.
8. Return the answer and remaining quota.

Until this endpoint is deployed, the app remains safe: it does not expose a provider key, stores the student's own conversation, and shows a clearly limited local fallback instead of pretending that a live provider is connected.
