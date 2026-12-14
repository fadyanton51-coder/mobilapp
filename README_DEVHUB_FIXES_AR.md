# DevHub targeted fixes

This update contains:
1. Removes the WhatsApp shortcut from the public developer profile; the phone call shortcut remains.
2. Keeps the private chat header as photo + developer name, and adds a Clear chat action in the top-right menu. Clearing permanently deletes the conversation messages for every participant after confirmation.
3. Calls Zego invitation initialization immediately before sending an invitation, so the pageManager-null assertion is avoided when valid Zego credentials are supplied.

## Apply
Extract this ZIP into the project root and allow it to overwrite the included files.

Then deploy the updated Firestore rules:
`firebase deploy --only firestore:rules --project github-devhub`

## Zego App Sign is required
The app already contains App ID `1052632861`, but App Sign is read from the compile-time variable `ZEGO_APP_SIGN`. Get the App Sign from the Zego Console (do not paste it into chat or commit it to Git). Run the app from PowerShell using:

`flutter run --dart-define=ZEGO_APP_SIGN=YOUR_REAL_ZEGO_APP_SIGN`

Replace `YOUR_REAL_ZEGO_APP_SIGN` locally with the actual value. Without it, Zego initialization intentionally stops with a clear error; invitations cannot work.

Note: The clear-chat rule allows any member of that chat to delete messages. The UI displays a confirmation warning because this affects every participant.
