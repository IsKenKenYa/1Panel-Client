import { HarmonyAIPage } from './HarmonyAIPage';
import { HarmonyVMPage } from './HarmonyVMPage';
import { HarmonyAlertPage } from './HarmonyAlertPage';

@Component
export struct HarmonyComputePage {
  @Prop initialRoute: string = '/ai';
  @Prop routeArguments: Map<string, Object | null> = new Map<string, Object | null>();
  @Prop inTab: boolean = false;

  build() {
    Column() {
      if (this.initialRoute === '/vm') {
        HarmonyVMPage({ initialRoute: this.initialRoute, routeArguments: this.routeArguments, inTab: this.inTab })
      } else if (this.initialRoute === '/alert') {
        HarmonyAlertPage()
      } else {
        HarmonyAIPage({ initialRoute: this.initialRoute, routeArguments: this.routeArguments, inTab: this.inTab })
      }
    }
    .width('100%')
    .height('100%')
  }
}
