# Native Safari Web Extension scaffold

These files are the native iOS Safari Web Extension entry point.

They are source files only. The current GitHub Actions workflow runs `flutter create`
and does not yet create an Xcode app-extension target or embed an `.appex` into
the Runner app. Therefore this scaffold is not yet packaged into the IPA.

The next integration step must add a Safari Web Extension target in the generated
Xcode project, set its bundle identifier and deployment target, include the
`safari-extension` web resources in the extension bundle, and embed/sign the
extension with the containing iOS app.

An unsigned build is not directly installable on iPhone; installation requires
valid signing and provisioning.