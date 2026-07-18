import { ThemeManager } from './ThemeManager';
import { ColorScheme } from './ThemeModel';

/**
 * 磨砂玻璃卡片组件
 * 使用backdrop-filter实现毛玻璃效果
 */
@Component
export struct GlassCard {
  @Prop cardWidth: number | string = '100%';
  @Prop cardHeight: number | string = 'auto';
  @Prop cardPadding: number = 16;
  @Prop cardBorderRadius: number = 24;
  @Prop blurAmount: number = 20;
  @Prop cardOpacity: number = 0.75;
  @Prop showShadow: boolean = true;
  @Prop customBackground: string = '';
  
  @BuilderParam content: () => void;
  
  @State private colors: ColorScheme = ThemeManager.getInstance().getColors();
  
  aboutToAppear(): void {
    ThemeManager.getInstance().addListener(() => {
      this.colors = ThemeManager.getInstance().getColors();
    });
  }
  
  build() {
    Column() {
      if (this.content) {
        this.content();
      }
    }
    .width(this.cardWidth)
    .height(this.cardHeight)
    .padding(this.cardPadding)
    .borderRadius(this.cardBorderRadius)
    .backgroundColor(this.customBackground || this.colors.glassBackground)
    .backdropBlur(this.blurAmount)
    .opacity(this.cardOpacity)
    .shadow(
      this.showShadow ? {
        radius: 16,
        color: this.colors.shadow,
        offsetX: 0,
        offsetY: 4
      } : {
        radius: 0,
        color: 'transparent',
        offsetX: 0,
        offsetY: 0
      }
    )
  }
}
