# Homey App Publish

This GitHub Action will publish a Homey app to the Homey App Store.

The Action uses the Homey CLI installed in its Docker image. An app's local
CLI dependency does not affect the version used by the Action.

## Inputs

### personal_access_token

The app's owner Personal Access Token. This can be found at https://tools.developer.homey.app/me.

## Outputs

Both URLs come from the result of `homey app publish --json`. The Action does
not read the generated root `app.json`.

### url

The app page in Homey Developer Tools.

### build_url

The page for the uploaded build, where you can publish it.

## Example usage

```yaml
name: Publish Homey App
on:
  workflow_dispatch:

jobs:
    main:
      name: Publish Homey App
      runs-on: ubuntu-latest
      steps:
        - uses: actions/checkout@v4

        - name: Publish
          uses: athombv/github-action-homey-app-publish@master
          id: publish
          with:
            personal_access_token: ${{ secrets.HOMEY_PAT }}

        - name: URL
          run: |
            echo "Manage your app at ${{ steps.publish.outputs.url }}." >> "$GITHUB_STEP_SUMMARY"
            echo "Publish this build at ${{ steps.publish.outputs.build_url }}." >> "$GITHUB_STEP_SUMMARY"
```
