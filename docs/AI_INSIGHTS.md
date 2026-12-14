## AI Insights

GitHub DevHub integrates a generative AI feature powered by Google's Gemini model through a secure Cloudflare Worker backend. The Flutter application sends the selected developer's public GitHub profile and repository metadata to the backend, together with a Firebase Authentication ID token for user verification.

The Cloudflare Worker validates the Firebase token and securely communicates with the Gemini API using a server-side API key. This approach prevents the Gemini API key from being exposed or embedded in the mobile application.

The AI-generated insights provide:
- Developer level estimation and specialization analysis.
- Identification of strengths and weaknesses based on available GitHub statistics.
- Repository improvement recommendations.
- A personalized 30-day learning roadmap.
- Suggested projects with technologies and difficulty levels.
- An overall assessment of the developer's public GitHub profile.

The analysis is based on the public profile and repository metadata provided to the backend. It does not claim to inspect repository source code or README files unless their contents are explicitly retrieved and included in the request.

The implementation also includes loading and error states with a retry option. If the AI service is unavailable, the application should communicate the failure clearly rather than presenting generated results as verified facts.

**Security considerations:** The Gemini API key is stored as a Cloudflare Worker secret and is never included in the Flutter application. Requests are authenticated using Firebase ID tokens.
