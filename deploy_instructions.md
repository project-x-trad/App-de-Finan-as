# Deploy Instructions - Forecast App

This guide details how to deploy the **Forecast** app to Firebase Hosting.

## Prerequisites
1. **Firebase CLI**: Ensure you have the Firebase CLI installed.
   ```bash
   npm install -g firebase-tools
   ```
2. **Login**: Log in to your Google Account.
   ```bash
   firebase login
   ```

## Step 1: Initialize Firebase
Run the following command in the project root:
```bash
firebase init hosting
```
- Select **Use an existing project** (or create one).
- **Public directory**: Type `build/web`.
- **Configure as a single-page app**: Yes (`y`).
- **Set up automatic builds and deploys with GitHub**: No (`n`).

## Step 2: Build for Web
Generate the production bundle.
```bash
flutter build web --release --no-tree-shake-icons
```

## Step 3: Deploy
Push the files to Firebase.
```bash
firebase deploy --only hosting
```

## Verification
Open the URL provided by the CLI (e.g., `https://your-project.web.app`) to verify the app is running.
