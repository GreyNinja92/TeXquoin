import Foundation
import TeXsuiteCore

// TeX Live's scripts run this app as `gpg` to check signatures; anything else is the app itself.
if CommandLine.arguments.dropFirst().first == "--gpg" {
    exit(TeXLiveSignature.runAsGPG(Array(CommandLine.arguments.dropFirst(2))))
}
TeXsuiteApp.main()
