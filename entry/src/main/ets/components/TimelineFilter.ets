/**
 * 时间范围接口
 */
export interface TimeRange {
  startTime: number;
  endTime: number;
  label: string;
}

/**
 * 快捷筛选类型
 */
export type QuickFilterType = 'last_year_today' | 'before_pandemic' | 'last_week' | 'last_month' | 'last_year';

/**
 * 时间轴筛选器配置
 */
export interface TimelineConfig {
  minYear: number;        // 最小年份
  maxYear: number;        // 最大年份
  maxYearsAgo: number;    // 最多往前推几年
}

/**
 * 默认配置
 */
export const DEFAULT_TIMELINE_CONFIG: TimelineConfig = {
  minYear: 2015,
  maxYear: new Date().getFullYear(),
  maxYearsAgo: 5
};

/**
 * 时间轴筛选器组件（手机版 - 底部）
 */
@Component
export struct TimelineFilterPhone {
  @Link selectedTimeRange: TimeRange;
  @Link timelinePosition: number;
  @Prop config: TimelineConfig = DEFAULT_TIMELINE_CONFIG;
  
  onTimeRangeChange?: (range: TimeRange) => void;

  /**
   * 时间轴滑块变化
   */
  private onSliderChange(value: number): void {
    this.timelinePosition = value;
    const now = Date.now();
    const oneYear = 365 * 24 * 60 * 60 * 1000;
    const yearsAgo = (100 - value) / 100 * this.config.maxYearsAgo;
    
    this.selectedTimeRange = {
      startTime: now - yearsAgo * oneYear,
      endTime: now,
      label: this.getTimeRangeLabel(yearsAgo)
    };
    
    if (this.onTimeRangeChange) {
      this.onTimeRangeChange(this.selectedTimeRange);
    }
  }

  /**
   * 快捷筛选
   */
  private onQuickFilter(filter: QuickFilterType): void {
    const now = Date.now();
    const oneYear = 365 * 24 * 60 * 60 * 1000;
    
    switch (filter) {
      case 'last_year_today':
        this.selectedTimeRange = {
          startTime: now - oneYear - 24 * 60 * 60 * 1000,
          endTime: now - oneYear + 24 * 60 * 60 * 1000,
          label: '去年今日'
        };
        this.timelinePosition = 80;
        break;
        
      case 'before_pandemic':
        const pandemicStart = new Date('2020-01-01').getTime();
        this.selectedTimeRange = {
          startTime: new Date(`${this.config.minYear}-01-01`).getTime(),
          endTime: pandemicStart,
          label: '疫情前'
        };
        this.timelinePosition = 0;
        break;
        
      case 'last_week':
        this.selectedTimeRange = {
          startTime: now - 7 * 24 * 60 * 60 * 1000,
          endTime: now,
          label: '最近一周'
        };
        this.timelinePosition = 98;
        break;
        
      case 'last_month':
        this.selectedTimeRange = {
          startTime: now - 30 * 24 * 60 * 60 * 1000,
          endTime: now,
          label: '最近一月'
        };
        this.timelinePosition = 95;
        break;
        
      case 'last_year':
        this.selectedTimeRange = {
          startTime: now - oneYear,
          endTime: now,
          label: '最近一年'
        };
        this.timelinePosition = 80;
        break;
    }
    
    if (this.onTimeRangeChange) {
      this.onTimeRangeChange(this.selectedTimeRange);
    }
  }

  /**
   * 获取时间范围标签
   */
  private getTimeRangeLabel(yearsAgo: number): string {
    if (yearsAgo < 0.02) return '最近一周';
    else if (yearsAgo < 0.08) return '最近一月';
    else if (yearsAgo < 1) return `最近${Math.floor(yearsAgo * 12)}个月`;
    else return `最近${yearsAgo.toFixed(1)}年`;
  }

  build() {
    Column() {
      // 快捷筛选标签
      Row() {
        Button('去年今日')
          .fontSize(12)
          .height(32)
          .backgroundColor(this.selectedTimeRange.label === '去年今日' ? '#4A90E2' : '#F0F0F0')
          .fontColor(this.selectedTimeRange.label === '去年今日' ? Color.White : '#666666')
          .borderRadius(16)
          .onClick(() => this.onQuickFilter('last_year_today'))
        
        Blank().width(8)
        
        Button('疫情前')
          .fontSize(12)
          .height(32)
          .backgroundColor(this.selectedTimeRange.label === '疫情前' ? '#4A90E2' : '#F0F0F0')
          .fontColor(this.selectedTimeRange.label === '疫情前' ? Color.White : '#666666')
          .borderRadius(16)
          .onClick(() => this.onQuickFilter('before_pandemic'))
        
        Blank().width(8)
        
        Button('最近一周')
          .fontSize(12)
          .height(32)
          .backgroundColor(this.selectedTimeRange.label === '最近一周' ? '#4A90E2' : '#F0F0F0')
          .fontColor(this.selectedTimeRange.label === '最近一周' ? Color.White : '#666666')
          .borderRadius(16)
          .onClick(() => this.onQuickFilter('last_week'))
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .margin({ bottom: 12 })
      
      // 时间轴滑块
      Row() {
        Text(`${this.config.maxYearsAgo}年前`)
          .fontSize(10)
          .fontColor('#999999')
        
        Slider({
          value: this.timelinePosition,
          min: 0,
          max: 100,
          step: 1
        })
          .layoutWeight(1)
          .blockColor('#4A90E2')
          .trackColor('#E0E0E0')
          .selectedColor('#4A90E2')
          .onChange((value: number) => {
            this.onSliderChange(value);
          })
        
        Text('现在')
          .fontSize(10)
          .fontColor('#999999')
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      
      // 当前时间范围
      Text(this.selectedTimeRange.label)
        .fontSize(12)
        .fontColor('#4A90E2')
        .margin({ top: 8 })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 16, bottom: 24 })
    .backgroundColor(Color.White)
    .borderRadius({ topLeft: 24, topRight: 24 })
    .shadow({ radius: 8, color: '#00000020', offsetX: 0, offsetY: -4 })
  }
}

/**
 * 时间轴筛选器组件（平板/PC版 - 左侧边栏）
 */
@Component
export struct TimelineFilterTablet {
  @Link selectedTimeRange: TimeRange;
  @Link timelinePosition: number;
  @Prop config: TimelineConfig = DEFAULT_TIMELINE_CONFIG;
  
  onTimeRangeChange?: (range: TimeRange) => void;

  private onSliderChange(value: number): void {
    this.timelinePosition = value;
    const now = Date.now();
    const oneYear = 365 * 24 * 60 * 60 * 1000;
    const yearsAgo = (100 - value) / 100 * this.config.maxYearsAgo;
    
    this.selectedTimeRange = {
      startTime: now - yearsAgo * oneYear,
      endTime: now,
      label: this.getTimeRangeLabel(yearsAgo)
    };
    
    if (this.onTimeRangeChange) {
      this.onTimeRangeChange(this.selectedTimeRange);
    }
  }

  private onQuickFilter(filter: QuickFilterType): void {
    const now = Date.now();
    const oneYear = 365 * 24 * 60 * 60 * 1000;
    
    switch (filter) {
      case 'last_year_today':
        this.selectedTimeRange = {
          startTime: now - oneYear - 24 * 60 * 60 * 1000,
          endTime: now - oneYear + 24 * 60 * 60 * 1000,
          label: '去年今日'
        };
        this.timelinePosition = 80;
        break;
        
      case 'before_pandemic':
        const pandemicStart = new Date('2020-01-01').getTime();
        this.selectedTimeRange = {
          startTime: new Date(`${this.config.minYear}-01-01`).getTime(),
          endTime: pandemicStart,
          label: '疫情前'
        };
        this.timelinePosition = 0;
        break;
        
      case 'last_week':
        this.selectedTimeRange = {
          startTime: now - 7 * 24 * 60 * 60 * 1000,
          endTime: now,
          label: '最近一周'
        };
        this.timelinePosition = 98;
        break;
        
      case 'last_month':
        this.selectedTimeRange = {
          startTime: now - 30 * 24 * 60 * 60 * 1000,
          endTime: now,
          label: '最近一月'
        };
        this.timelinePosition = 95;
        break;
        
      case 'last_year':
        this.selectedTimeRange = {
          startTime: now - oneYear,
          endTime: now,
          label: '最近一年'
        };
        this.timelinePosition = 80;
        break;
    }
    
    if (this.onTimeRangeChange) {
      this.onTimeRangeChange(this.selectedTimeRange);
    }
  }

  private getTimeRangeLabel(yearsAgo: number): string {
    if (yearsAgo < 0.02) return '最近一周';
    else if (yearsAgo < 0.08) return '最近一月';
    else if (yearsAgo < 1) return `最近${Math.floor(yearsAgo * 12)}个月`;
    else return `最近${yearsAgo.toFixed(1)}年`;
  }

  build() {
    Column() {
      Text('时间筛选')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor('#1A1A1A')
        .margin({ bottom: 16 })
      
      // 快捷筛选标签
      Column() {
        Button('去年今日')
          .width('100%')
          .height(36)
          .backgroundColor(this.selectedTimeRange.label === '去年今日' ? '#4A90E2' : '#F0F0F0')
          .fontColor(this.selectedTimeRange.label === '去年今日' ? Color.White : '#666666')
          .borderRadius(18)
          .onClick(() => this.onQuickFilter('last_year_today'))
        
        Button('疫情前')
          .width('100%')
          .height(36)
          .margin({ top: 8 })
          .backgroundColor(this.selectedTimeRange.label === '疫情前' ? '#4A90E2' : '#F0F0F0')
          .fontColor(this.selectedTimeRange.label === '疫情前' ? Color.White : '#666666')
          .borderRadius(18)
          .onClick(() => this.onQuickFilter('before_pandemic'))
        
        Button('最近一周')
          .width('100%')
          .height(36)
          .margin({ top: 8 })
          .backgroundColor(this.selectedTimeRange.label === '最近一周' ? '#4A90E2' : '#F0F0F0')
          .fontColor(this.selectedTimeRange.label === '最近一周' ? Color.White : '#666666')
          .borderRadius(18)
          .onClick(() => this.onQuickFilter('last_week'))
        
        Button('最近一月')
          .width('100%')
          .height(36)
          .margin({ top: 8 })
          .backgroundColor(this.selectedTimeRange.label === '最近一月' ? '#4A90E2' : '#F0F0F0')
          .fontColor(this.selectedTimeRange.label === '最近一月' ? Color.White : '#666666')
          .borderRadius(18)
          .onClick(() => this.onQuickFilter('last_month'))
      }
      .width('100%')
      .margin({ bottom: 16 })
      
      // 时间轴滑块（垂直）
      Column() {
        Text('现在')
          .fontSize(10)
          .fontColor('#999999')
        
        Slider({
          value: this.timelinePosition,
          min: 0,
          max: 100,
          step: 1
        })
          .width('100%')
          .blockColor('#4A90E2')
          .trackColor('#E0E0E0')
          .selectedColor('#4A90E2')
          .onChange((value: number) => {
            this.onSliderChange(value);
          })
        
        Text(`${this.config.maxYearsAgo}年前`)
          .fontSize(10)
          .fontColor('#999999')
      }
      .width('100%')
      
      // 当前时间范围
      Text(this.selectedTimeRange.label)
        .fontSize(12)
        .fontColor('#4A90E2')
        .margin({ top: 8 })
    }
    .width(200)
    .padding(16)
    .backgroundColor(Color.White)
    .borderRadius({ topLeft: 24, bottomLeft: 24 })
    .shadow({ radius: 8, color: '#00000020', offsetX: -4, offsetY: 0 })
  }
}
