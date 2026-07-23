/**
 * ============================================================
 *  统一底部导航栏组件
 *  用于所有页面的底部导航，保持一致的UI和交互
 * ============================================================
 */

import router from '@ohos.router';
import { ThemeManager } from '../theme/ThemeManager';
import { ColorScheme } from '../theme/ThemeModel';

/** 底部导航项 */
interface TabItem {
  icon: string;
  label: string;
  route?: string; // 路由路径
}

/**
 * 底部导航栏组件
 * 使用方式：
 * BottomNavBar({ currentTab: 0 }) // 0=首页, 1=星图, 3=足迹, 4=我的
 */
@Component
export struct BottomNavBar {
  // 当前选中的tab索引
  @Prop currentTab: number = 0;
  
  // 主题颜色
  private colors: ColorScheme = ThemeManager.getInstance().getColors();
  
  // 底部导航项配置
  private tabs: TabItem[] = [
    { icon: '🏠', label: '首页', route: 'pages/IndexPage' },
    { icon: '🗺', label: '星图', route: 'pages/MapHomePage' },
    { icon: '', label: 'fab' }, // 中央悬浮按钮占位
    { icon: '👣', label: '足迹', route: 'pages/FootprintPage' },
    { icon: '👤', label: '我的', route: 'pages/ProfilePage' }
  ];
  
  /**
   * 处理tab导航跳转
   */
  private async handleTabNavigation(index: number): Promise<void> {
    const tab = this.tabs[index];
    
    // 如果是当前页面，不跳转
    if (index === this.currentTab) {
      return;
    }
    
    // 中央按钮不处理
    if (index === 2) {
      return;
    }
    
    // 跳转到对应页面
    if (tab.route) {
      try {
        await router.pushUrl({
          url: tab.route
        });
      } catch (error) {
        console.error(`[BottomNavBar] Navigation failed: ${error}`);
      }
    }
  }
  
  build() {
    Stack() {
      Row() {
        ForEach(this.tabs, (tab: TabItem, index: number) => {
          if (index === 2) {
            // 中央悬浮按钮占位
            Column() { }.width(64)
          } else {
            Column({ space: 3 }) {
              Text(tab.icon)
                .fontSize(20)
                .opacity(this.currentTab === index ? 1.0 : 0.45)
              Text(tab.label)
                .fontSize(10)
                .fontColor(this.currentTab === index ? this.colors.accent : this.colors.textSecondary)
            }
            .layoutWeight(1)
            .onClick(() => {
              this.handleTabNavigation(index);
            })
          }
        }, (tab: TabItem, index: number) => tab.label + index)
      }
      .width('100%')
      .height(56)
      .justifyContent(FlexAlign.SpaceEvenly)
      .alignItems(VerticalAlign.Bottom)
      .padding({ bottom: 8 })
      
      // 中央悬浮按钮（创建记忆）
      Column() {
        Text('✚')
          .fontSize(28)
          .fontColor('#FFFFFF')
          .fontWeight(FontWeight.Bold)
      }
      .width(56)
      .height(56)
      .borderRadius(28)
      .backgroundColor(this.colors.accent)
      .justifyContent(FlexAlign.Center)
      .shadow({
        radius: 12,
        color: '#40000000',
        offsetX: 0,
        offsetY: 4
      })
      .onClick(async () => {
        try {
          await router.pushUrl({
            url: 'pages/CreateMemoryPage'
          });
        } catch (error) {
          console.error(`[BottomNavBar] Navigate to create page failed: ${error}`);
        }
      })
    }
    .width('100%')
    .height(80)
    .backgroundColor(this.colors.cardBackground)
    .border({
      width: { top: 0.5 },
      color: { top: this.colors.divider }
    })
  }
}
