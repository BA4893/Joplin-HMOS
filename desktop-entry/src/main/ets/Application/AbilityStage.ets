// Copyright (c) 2024 Huawei Device Co., Ltd. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import { WebAbilityStage } from 'web_engine';
import { AbilityConstant } from '@kit.AbilityKit';
import { JoplinQuitSignal } from '../utils/JoplinQuitSignal';

export default class MyAbilityStage extends WebAbilityStage {
  onCreate(): void {
    super.onCreate();
  }

  async onPrepareTerminationAsync(): Promise<AbilityConstant.PrepareTermination> {
    // Ask the Electron main process to run Joplin's own quit flow. Returning
    // CANCEL prevents HarmonyOS from forcibly terminating the app while that
    // flow is still saving state and closing its renderer windows. The app
    // exits itself after the request is consumed by ohos-system-theme.cjs.
    const signaled = JoplinQuitSignal.request(this.context);
    if (!signaled) {
      console.error('JoplinAbilityStage: unable to publish quit request');
    }
    return AbilityConstant.PrepareTermination.CANCEL;
  }
}
