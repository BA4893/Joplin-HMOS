#pragma once

#include "RNOH/ArkTSTurboModule.h"

namespace rnoh {

class JoplinHarmonyTurboModule : public ArkTSTurboModule {
 public:
  JoplinHarmonyTurboModule(
      const ArkTSTurboModule::Context ctx,
      const std::string name);
};

} // namespace rnoh
