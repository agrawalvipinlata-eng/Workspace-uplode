# SRBS AI data architecture and limits

## Current safe defaults

The app sends a maximum of **30 AI messages per student per day** when the secure backend enforces the quota. It also limits a question to 4,000 characters and an image to 8 MB. The current client-side constant is only a usability guard; a student cannot be trusted to enforce billing or limits, so the backend must return HTTP 429 when the quota is reached.

The app marks AI conversations, messages and uploaded images with a **7-day retention window**. Firebase TTL/cleanup is not automatic just because `expiresAt` exists: the backend deployment must enable a scheduled cleanup job that deletes expired message documents, recursively removes expired conversation subcollections, and removes the matching Storage object.

## Will Firebase become too large?

For 500 students at 30 requests/day, the worst-case input is about 15,000 requests/day. If every request creates one student message and one assistant message, that is about 900,000 message documents per 30 days. That is not a hard Firestore document-count limit, but it can create unnecessary read/write and storage cost if retained forever. The app therefore does not promise unlimited free chat history.

## Recommended production split

### Selected closest-to-free stack

For the first school pilot, use **Gemini 2.5 Flash-Lite** for normal text questions and Cloudflare R2 Standard for private image objects. Gemini's free tier is rate-limited rather than unlimited, and Cloudflare R2's free tier is 10 GB-month plus operation quotas, so this is the closest practical low-cost option—not an unlimited promise. The backend should use the text model only for text requests and add a separate vision/image route only when a student attaches an image.

Because the free AI tier may have different data-use terms from a paid tier, the school administrator must review the provider's current terms before sending identifiable student information. The app should instruct students not to upload Aadhaar, medical records, phone numbers or other sensitive documents to the AI.

- **Firebase Auth:** identity, role and account status only.
- **Firestore:** the active conversation index, the last 7 days of message metadata, quota counters and operational usage summaries.
- **Cloudflare R2 or S3-compatible object storage:** uploaded images and archived transcripts. Keep images private and serve them through short-lived signed URLs.
- **PostgreSQL/Neon/Supabase or Cloud SQL:** long-term conversation records, moderation flags, usage ledger and admin analytics. This is the separate database to use when the school wants history beyond 7 days.
- **Secure AI API:** verifies Firebase ID tokens, applies per-student and school-wide budgets, calls the provider with a server secret, and writes only the assistant result back to the active thread.

The Flutter app already sends `storageMode: managed-backend` and `retentionDays: 7` so the backend can move to this split without another APK UI redesign. The provider key must never be placed in Flutter, Firestore, R2 public metadata, or a GitHub workflow log.

## Budget controls

Start with 30 messages/student/day, 5 requests/minute/student, one image/request, 8 MB/image and a school monthly budget document. Track input tokens, output tokens, model route, estimated cost and latency. When either the student quota or monthly school budget is exhausted, return a friendly 429 response; do not silently call the provider.

A scheduled backend job should:

1. archive messages older than 7 days to the separate database or encrypted object storage;
2. delete the Firestore message and thread documents after a successful archive;
3. delete expired image objects;
4. aggregate daily usage and cost by student and school;
5. alert the admin before the monthly budget is exhausted.

Until the secure endpoint and separate database credentials are deployed, the APK remains in safe fallback mode. It will not claim to have unlimited provider-backed AI, and it will not expose an API key.
