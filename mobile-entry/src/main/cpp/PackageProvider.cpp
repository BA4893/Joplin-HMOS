#include "RNOH/PackageProvider.h"
#include "ClipboardPackage.h"
#include "DocumentPickerPackage.h"
#include "FileViewerPackage.h"
#include "InappbrowserRebornPackage.h"
#include "JoplinHarmonyPackage.h"
#include "PermissionsPackage.h"
#include "RNCNetInfoPackage.h"
#include "RNDeviceInfoPackage.h"
#include "RNImagePickerPackage.h"
#include "RNLocalizePackage.h"
#include "RNSharePackage.h"
#include "SVGPackage.h"
#include "SafeAreaViewPackage.h"
#include "SqliteStoragePackage.h"
#include "WebViewPackage.h"

using namespace rnoh;

std::vector<std::shared_ptr<Package>> PackageProvider::getPackages(Package::Context ctx) {
    return {
        std::make_shared<ClipboardPackage>(ctx),
        std::make_shared<RNCNetInfoPackage>(ctx),
        std::make_shared<RNDeviceInfoPackage>(ctx),
        std::make_shared<DocumentPickerPackage>(ctx),
        std::make_shared<FileViewerPackage>(ctx),
        std::make_shared<RNImagePickerPackage>(ctx),
        std::make_shared<InappbrowserRebornPackage>(ctx),
        std::make_shared<RNLocalizePackage>(ctx),
        std::make_shared<PermissionsPackage>(ctx),
        std::make_shared<SafeAreaViewPackage>(ctx),
        std::make_shared<RNSharePackage>(ctx),
        std::make_shared<SqliteStoragePackage>(ctx),
        std::make_shared<SVGPackage>(ctx),
        std::make_shared<WebViewPackage>(ctx),
        std::make_shared<JoplinHarmonyPackage>(ctx),
    };
}
