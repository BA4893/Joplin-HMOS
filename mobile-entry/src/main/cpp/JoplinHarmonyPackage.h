#pragma once

#include "JoplinHarmonyTurboModule.h"
#include "RNOH/Package.h"
#include "RNOHCorePackage/TurboModules/Animated/NativeAnimatedTurboModule.h"

namespace rnoh {

class JoplinHarmonyTurboModuleFactoryDelegate
    : public TurboModuleFactoryDelegate {
 public:
  SharedTurboModule createTurboModule(
      Context ctx,
      const std::string& name) const override {
    if (name == "JoplinHarmony" || name == "RNGetRandomValues") {
      return std::make_shared<JoplinHarmonyTurboModule>(ctx, name);
    }
    if (name == "NativeAnimatedModule" || name == "NativeAnimatedTurboModule") {
      return std::make_shared<NativeAnimatedTurboModule>(ctx, name);
    }
    return nullptr;
  }
};

class JoplinHarmonyPackage : public Package {
 public:
  JoplinHarmonyPackage(Package::Context ctx) : Package(ctx) {}

  std::unique_ptr<TurboModuleFactoryDelegate>
  createTurboModuleFactoryDelegate() override {
    return std::make_unique<JoplinHarmonyTurboModuleFactoryDelegate>();
  }
};

} // namespace rnoh
