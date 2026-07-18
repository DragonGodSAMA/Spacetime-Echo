/**
 * ============================================================
 *  时空回响 · 首页（Home）
 *  建议路径：entry/src/main/ets/pages/Index.ets
 *  设计：深空沉浸底 + 回响雷达动效 + 附近记忆卡片流
 *  说明：页面使用模拟数据，接入本地存储后替换 echoes / 统计数值即可
 * ============================================================
 */

import router from '@ohos.router';
import prompt from '@ohos.prompt';
import geoLocationManager from '@ohos.geoLocationManager';
import abilityAccessCtrl, { Permissions } from '@ohos.abilityAccessCtrl';
import common from '@ohos.app.ability.common';
import { ThemeManager } from '../theme/ThemeManager';
import { ColorScheme } from '../theme/ThemeModel';

/** 回响内容类型 */
enum EchoKind {
  IMAGE = 0,
  VOICE = 1,
  VIDEO = 2
}

/** 附近的回响（接入时可替换为项目既有数据模型） */
interface NearbyEcho {
  id: string;
  title: string;
  location: string;
  distance: string;
  timeAgo: string;
  kind: EchoKind;
  resonance: number;   // 共鸣次数
  coverStart: string;  // 封面渐变起色（接入图片后替换为 coverUrl）
  coverEnd: string;    // 封面渐变止色
  mark: string;        // 封面装饰符号
}

/** 星光粒子 */
interface StarPoint {
  x: number;
  y: number;
  size: number;
  o: number;
}

/** 底部导航项 */
interface TabItem {
  icon: string;
  label: string;
}

@Entry
@Component
struct Index {
  // ---------- 主题系统 ----------
  @State private colors: ColorScheme = ThemeManager.getInstance().getColors();

  // ---------- 定位状态 ----------
  @State private currentLocationText: string = '正在定位...';
  @State private currentLatitude: number = 0;
  @State private currentLongitude: number = 0;

  // ---------- 动画状态 ----------
  @State private rippleScale1: number = 0.45;
  @State private rippleOpacity1: number = 0.6;
  @State private rippleScale2: number = 0.45;
  @State private rippleOpacity2: number = 0.6;
  @State private rippleScale3: number = 0.45;
  @State private rippleOpacity3: number = 0.6;
  @State private scanAngle: number = 0;
  @State private glowOpacity: number = 1;
  @State private currentTab: number = 0;

  // ---------- 模拟数据（接入本地存储后替换为真实查询结果） ----------
  private echoes: NearbyEcho[] = [
    { id: 'e1', title: '断桥残雪的日落', location: '西湖 · 断桥', distance: '260m', timeAgo: '3 天前', kind: EchoKind.IMAGE, resonance: 128, coverStart: '#F6A6C1', coverEnd: '#8E6FD8', mark: '🌅' },
    { id: 'e2', title: '给十年后的自己', location: '宝石山顶', distance: '1.2km', timeAgo: '一周前', kind: EchoKind.VOICE, resonance: 86, coverStart: '#6DD5FA', coverEnd: '#5B86E5', mark: '🎙' },
    { id: 'e3', title: '雨夜书店的猫', location: '河坊街', distance: '800m', timeAgo: '半月前', kind: EchoKind.IMAGE, resonance: 203, coverStart: '#FAD961', coverEnd: '#F76B1C', mark: '🐈' },
    { id: 'e4', title: '钱塘江边的风', location: '城市阳台', distance: '2.8km', timeAgo: '一月前', kind: EchoKind.VIDEO, resonance: 64, coverStart: '#43E97B', coverEnd: '#38F9D7', mark: '🌊' },
    { id: 'e5', title: '灵隐的第一场雪', location: '灵隐寺', distance: '4.1km', timeAgo: '去年冬天', kind: EchoKind.VOICE, resonance: 342, coverStart: '#A8B5FF', coverEnd: '#667EEA', mark: '❄️' }
  ];

  private stars: StarPoint[] = [
    { x: 26, y: 48, size: 3, o: 0.9 },
    { x: 88, y: 120, size: 2, o: 0.5 },
    { x: 150, y: 36, size: 2, o: 0.7 },
    { x: 218, y: 88, size: 3, o: 0.6 },
    { x: 286, y: 42, size: 2, o: 0.8 },
    { x: 336, y: 130, size: 3, o: 0.5 },
    { x: 60, y: 210, size: 2, o: 0.6 },
    { x: 316, y: 220, size: 2, o: 0.7 },
    { x: 190, y: 160, size: 2, o: 0.4 }
  ];

  private tabs: TabItem[] = [
    { icon: '🏠', label: '首页' },
    { icon: '🗺', label: '星图' },
    { icon: '', label: 'fab' },
    { icon: '👣', label: '足迹' },
    { icon: '👤', label: '我的' }
  ];

  aboutToAppear(): void {
    this.playRadar();
    this.getCurrentLocation();
  }

  // ---------- 定位功能 ----------
  private async getCurrentLocation(): Promise<void> {
    try {
      // 请求定位权限
      const atManager = abilityAccessCtrl.createAtManager();
      const context = getContext(this) as common.UIAbilityContext;
      const permissions: Permissions[] = [
        'ohos.permission.APPROXIMATELY_LOCATION',
        'ohos.permission.LOCATION'
      ];

      const grantStatus = await atManager.requestPermissionsFromUser(context, permissions);
      const isLocationGranted = grantStatus.authResults[0] === 0 || grantStatus.authResults[1] === 0;

      if (!isLocationGranted) {
        this.currentLocationText = '定位权限未授予';
        return;
      }

      // 获取当前位置
      const request: geoLocationManager.SingleLocationRequest = {
        locatingPriority: geoLocationManager.LocatingPriority.PRIORITY_LOCATING_SPEED,
        locatingTimeoutMs: 10000
      };

      const location = await geoLocationManager.getCurrentLocation(request);
      this.currentLatitude = location.latitude;
      this.currentLongitude = location.longitude;

      // 使用逆地理编码获取地址名称
      const reverseGeocodeRequest: geoLocationManager.ReverseGeoCodeRequest = {
        latitude: location.latitude,
        longitude: location.longitude,
        maxItems: 1
      };

      geoLocationManager.getAddressesFromLocation(reverseGeocodeRequest, (err, data) => {
        if (err) {
          console.error('[IndexPage] getAddressesFromLocation error: ' + JSON.stringify(err));
          this.currentLocationText = '未知位置';
        } else if (data && data.length > 0) {
          const address = data[0];
          // 优先显示地点名称，其次显示区县名称
          const locationName = address.placeName || address.subLocality || address.locality || '未知位置';
          this.currentLocationText = locationName;
        } else {
          this.currentLocationText = '未知位置';
        }
      });
    } catch (error) {
      this.currentLocationText = '定位失败';
      console.error('定位失败:', error);
    }
  }

  // ---------- 雷达动效 ----------
  private playRadar(): void {
    // 三圈波纹错相位扩散
    animateTo({ duration: 3000, iterations: -1, curve: Curve.EaseOut }, () => {
      this.rippleScale1 = 2.2;
      this.rippleOpacity1 = 0;
    });
    setTimeout(() => {
      animateTo({ duration: 3000, iterations: -1, curve: Curve.EaseOut }, () => {
        this.rippleScale2 = 2.2;
        this.rippleOpacity2 = 0;
      });
    }, 1000);
    setTimeout(() => {
      animateTo({ duration: 3000, iterations: -1, curve: Curve.EaseOut }, () => {
        this.rippleScale3 = 2.2;
        this.rippleOpacity3 = 0;
      });
    }, 2000);

    // 扫描光束匀速旋转
    animateTo({ duration: 6000, iterations: -1, curve: Curve.Linear }, () => {
      this.scanAngle = 360;
    });

    // 星光 / 光点呼吸
    animateTo({ duration: 1600, iterations: -1, playMode: PlayMode.Alternate, curve: Curve.EaseInOut }, () => {
      this.glowOpacity = 0.3;
    });
  }

  private kindText(kind: EchoKind): string {
    if (kind === EchoKind.VOICE) {
      return '🎙 语音';
    }
    if (kind === EchoKind.VIDEO) {
      return '🎬 影像';
    }
    return '📷 图文';
  }

  build() {
    Stack() {
      // —— 背景：深空渐变（使用主题系统） ——
      Column() { }
      .width('100%')
      .height('100%')
      .linearGradient({
        angle: 160,
        colors: [
          [this.colors.primary + 'E6', 0.0],  // 90% opacity
          [this.colors.accent + 'E6', 0.5],
          [this.colors.primary + 'E6', 1.0]
        ]
      })

      // —— 星光层 ——
      Stack() {
        ForEach(this.stars, (s: StarPoint) => {
          Circle()
            .width(s.size)
            .height(s.size)
            .fill('#FFFFFF')
            .opacity(s.o)
            .position({ x: s.x, y: s.y })
        }, (s: StarPoint) => s.x + '_' + s.y)
      }
      .width('100%')
      .height(320)
      .position({ x: 0, y: 0 })
      .opacity(this.glowOpacity)

      // —— 主内容 ——
      Scroll() {
        Column() {
          this.TopBar()
          this.HeroTitle()
          this.RadarSection()
          this.StatsRow()
          this.SectionHeader('附近的回响', '查看全部')
          this.EchoList()
          this.LetterCard()
          Blank().height(120)
        }
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)

      // —— 底部导航 ——
      this.BottomBar()
    }
    .width('100%')
    .height('100%')
    .alignContent(Alignment.Bottom)
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM]) // API 11+，低版本可删除该行
  }

  // ================= 顶部栏 =================
  @Builder
  private TopBar() {
    Row() {
      Column({ space: 3 }) {
        Row({ space: 4 }) {
          Text('📍').fontSize(12)
          Text(this.currentLocationText)
            .fontSize(13)
            .fontColor(this.colors.textPrimary)
        }
        Text('今夜，有 5 段回响在附近苏醒')
          .fontSize(11)
          .fontColor(this.colors.textSecondary)
      }
      .alignItems(HorizontalAlign.Start)

      Blank()

      Row() {
        Text('🌙').fontSize(18)
      }
      .width(42)
      .height(42)
      .borderRadius(21)
      .justifyContent(FlexAlign.Center)
      .backgroundColor(this.colors.glassBackground)
      .border({ width: 1, color: this.colors.divider })
      .onClick(() => {
        ThemeManager.getInstance().toggleTheme();
      })
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 12 })
  }

  // ================= 标题区 =================
  @Builder
  private HeroTitle() {
    Column({ space: 10 }) {
      Text('时空回响')
        .fontSize(34)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.colors.textPrimary)
        .letterSpacing(8)
      Text('把 此 刻 ， 埋 进 时 光 里')
        .fontSize(13)
        .fontColor(this.colors.textSecondary)
        .letterSpacing(2)
    }
    .width('100%')
    .margin({ top: 24 })
  }

  // ================= 回响雷达 =================
  @Builder
  private RadarSection() {
    Column() {
      Stack() {
        // 外圈刻度环
        Circle()
          .width(250)
          .height(250)
          .fill(Color.Transparent)
          .stroke(this.colors.accent + '33')  // 20% opacity
          .strokeWidth(1)
          .strokeDashArray([2, 8])

        // 中圈
        Circle()
          .width(190)
          .height(190)
          .fill(Color.Transparent)
          .stroke(this.colors.accent + '1F')  // 12% opacity
          .strokeWidth(1)

        // 旋转扫描光束
        Row()
          .width(190)
          .height(190)
          .borderRadius(95)
          .sweepGradient({
            center: ['50%', '50%'],
            start: 0,
            end: 360,
            colors: [
              [this.colors.accent + '00', 0.0],  // 0% opacity
              [this.colors.accent + '4D', 1.0]   // 30% opacity
            ]
          })
          .rotate({ angle: this.scanAngle })

        // 三圈扩散波纹
        Circle()
          .width(140)
          .height(140)
          .fill(Color.Transparent)
          .stroke(this.colors.accent + 'E6')  // 90% opacity
          .strokeWidth(1.5)
          .scale({ x: this.rippleScale1, y: this.rippleScale1 })
          .opacity(this.rippleOpacity1)
        Circle()
          .width(140)
          .height(140)
          .fill(Color.Transparent)
          .stroke(this.colors.accent + 'E6')
          .strokeWidth(1.5)
          .scale({ x: this.rippleScale2, y: this.rippleScale2 })
          .opacity(this.rippleOpacity2)
        Circle()
          .width(140)
          .height(140)
          .fill(Color.Transparent)
          .stroke(this.colors.accent + 'E6')
          .strokeWidth(1.5)
          .scale({ x: this.rippleScale3, y: this.rippleScale3 })
          .opacity(this.rippleOpacity3)

        // 漂浮的记忆光点
        this.EchoDot(196, 46, this.colors.accent, '260m')
        this.EchoDot(30, 96, this.colors.primary, '800m')
        this.EchoDot(160, 206, this.colors.accent, '1.2km')

        // 中心：AR 寻迹按钮
        Column({ space: 3 }) {
          Text('✦').fontSize(20).fontColor(Color.White)
          Text('AR 寻迹')
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(Color.White)
          Text('还原 Ta 的视角')
            .fontSize(8)
            .fontColor(this.colors.textSecondary)
        }
        .width(96)
        .height(96)
        .borderRadius(48)
        .justifyContent(FlexAlign.Center)
        .linearGradient({
          angle: 135,
          colors: [
            [this.colors.accent, 0.0],
            [this.colors.primary, 1.0]
          ]
        })
        .shadow({
          radius: 36,
          color: this.colors.accent + '8C',  // 55% opacity
          offsetX: 0,
          offsetY: 0
        })
        .onClick(() => {
          // 跳转到地图探索页面
          router.pushUrl({ url: 'pages/MapExplorePage' });
        })
      }
      .width(250)
      .height(250)
      .margin({ top: 26 })

      // 扫描状态提示
      Row({ space: 6 }) {
        Row()
          .width(6)
          .height(6)
          .borderRadius(3)
          .backgroundColor(this.colors.accent)
          .opacity(this.glowOpacity)
        Text('回响雷达扫描中 · 3km 内发现 5 段记忆')
          .fontSize(11)
          .fontColor(this.colors.textSecondary)
      }
      .margin({ top: 16 })
    }
    .width('100%')
  }

  /** 雷达上的记忆光点 */
  @Builder
  private EchoDot(x: number, y: number, color: string, label: string) {
    Column({ space: 3 }) {
      Row()
        .width(10)
        .height(10)
        .borderRadius(5)
        .backgroundColor(color)
        .shadow({ radius: 10, color: color })
      Text(label)
        .fontSize(9)
        .fontColor(this.colors.textSecondary)
    }
    .position({ x: x, y: y })
    .opacity(this.glowOpacity)
    .onClick(() => {
      prompt.showToast({ message: '走近一点，唤醒这段回响' });
    })
  }

  // ================= 数据统计 =================
  @Builder
  private StatsRow() {
    Row() {
      Row() {
        // 我埋藏的 - 可点击跳转到足迹页面
        Column({ space: 4 }) {
          Text('12')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.colors.textPrimary)
          Text('我埋藏的')
            .fontSize(12)
            .fontColor(this.colors.textSecondary)
        }
        .layoutWeight(1)
        .onClick(() => {
          router.pushUrl({ url: 'pages/FootprintPage' });
        })
        
        this.StatDivider()
        this.StatCell('36', '次被唤醒')
        this.StatDivider()
        this.StatCell('5', '附近回响')
      }
      .width('100%')
      .padding({ top: 14, bottom: 14 })
      .borderRadius(18)
      .backgroundColor(this.colors.glassBackground)
      .border({ width: 1, color: this.colors.divider })
    }
    .width('100%')
    .padding({ left: 20, right: 20 })
    .margin({ top: 26 })
  }

  @Builder
  private StatCell(num: string, label: string) {
    Column({ space: 4 }) {
      Text(num)
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.colors.textPrimary)
      Text(label)
        .fontSize(11)
        .fontColor(this.colors.textSecondary)
    }
    .layoutWeight(1)
  }

  @Builder
  private StatDivider() {
    Divider()
      .vertical(true)
      .height(26)
      .color(this.colors.divider)
  }

  // ================= 分区标题 =================
  @Builder
  private SectionHeader(title: string, action: string) {
    Row() {
      Row({ space: 8 }) {
        Row()
          .width(4)
          .height(16)
          .borderRadius(2)
          .linearGradient({
            angle: 180,
            colors: [
              [this.colors.accent, 0.0],
              [this.colors.primary, 1.0]
            ]
          })
        Text(title)
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.colors.textPrimary)
      }

      Blank()

      Text(action + ' ›')
        .fontSize(12)
        .fontColor(this.colors.textSecondary)
    }
    .width('100%')
    .padding({ left: 20, right: 20 })
    .margin({ top: 26, bottom: 14 })
  }

  // ================= 附近的回响（横向卡片流） =================
  @Builder
  private EchoList() {
    List({ space: 14 }) {
      ForEach(this.echoes, (item: NearbyEcho) => {
        ListItem() {
          this.EchoCard(item)
        }
      }, (item: NearbyEcho) => item.id)
    }
    .listDirection(Axis.Horizontal)
    .width('100%')
    .height(190)
    .padding({ left: 20, right: 20, bottom: 6 })
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }

  @Builder
  private EchoCard(item: NearbyEcho) {
    Stack() {
      // 封面（接入图片后替换为 Image(item.coverUrl)）
      Column() { }
      .width(232)
      .height(180)
      .linearGradient({ angle: 135, colors: [[item.coverStart, 0.0], [item.coverEnd, 1.0]] })

      // 装饰符号
      Text(item.mark)
        .fontSize(60)
        .fontColor(Color.White)
        .opacity(0.4)
        .position({ x: 148, y: 10 })

      // 类型胶囊
      Row() {
        Text(this.kindText(item.kind))
          .fontSize(10)
          .fontColor(Color.White)
      }
      .padding({ left: 10, right: 10, top: 4, bottom: 4 })
      .borderRadius(10)
      .backgroundColor(this.colors.glassBackground)
      .position({ x: 12, y: 12 })

      // 底部压暗层
      Column() { }
      .width(232)
      .height(86)
      .position({ x: 0, y: 94 })
      .linearGradient({ 
        angle: 180, 
        colors: [
          [this.colors.primary + '00', 0.0],  // 0% opacity
          [this.colors.primary + 'D1', 1.0]   // 82% opacity
        ]
      })

      // 信息区
      Column({ space: 5 }) {
        Text(item.title)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.colors.textPrimary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Row({ space: 4 }) {
          Text('📍').fontSize(9)
          Text(item.location + ' · ' + item.distance)
            .fontSize(11)
            .fontColor(this.colors.textSecondary)
        }
        Row() {
          Text(item.timeAgo)
            .fontSize(10)
            .fontColor(this.colors.textHint)
          Blank()
          Text('✦ ' + item.resonance + ' 次共鸣')
            .fontSize(10)
            .fontColor(this.colors.accent)
        }
        .width('100%')
      }
      .width(232)
      .alignItems(HorizontalAlign.Start)
      .padding({ left: 14, right: 14 })
      .position({ x: 0, y: 102 })
    }
    .width(232)
    .height(180)
    .borderRadius(20)
    .clip(true)
    .onClick(() => {
      // 跳转到记忆详情页
      router.pushUrl({ url: 'pages/MemoryDetailPage', params: { memoryId: item.id } });
    })
  }

  // ================= 时光信笺 CTA =================
  @Builder
  private LetterCard() {
    Row() {
      Row({ space: 12 }) {
        Text('✉️').fontSize(26)
        Column({ space: 4 }) {
          Text('时光信笺')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.colors.textPrimary)
          Text('给未来的某个陌生人，留一句此刻的心情')
            .fontSize(11)
            .fontColor(this.colors.textSecondary)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text('去写一封')
          .fontSize(12)
          .fontColor(Color.White)
          .fontWeight(FontWeight.Medium)
          .padding({ left: 14, right: 14, top: 7, bottom: 7 })
          .borderRadius(14)
          .linearGradient({
            angle: 90,
            colors: [
              [this.colors.accent, 0.0],
              [this.colors.primary, 1.0]
            ]
          })
      }
      .width('100%')
      .padding(16)
      .borderRadius(18)
      .backgroundColor(this.colors.glassBackground)
      .border({ width: 1, color: this.colors.divider })
    }
    .width('100%')
    .padding({ left: 20, right: 20 })
    .margin({ top: 22 })
    .onClick(() => {
      // 跳转到创建记忆页面
      router.pushUrl({ url: 'pages/CreateMemoryPage' });
    })
  }

  // ================= 底部导航 =================
  @Builder
  private BottomBar() {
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
              this.currentTab = index;
              this.handleTabNavigation(index);
            })
          }
        }, (tab: TabItem, index: number) => tab.label + index)
      }
      .width('100%')
      .height(68)
      .padding({ left: 10, right: 10, top: 8, bottom: 14 })
      .backgroundColor(this.colors.navBackground + 'F0')  // 94% opacity
      .border({ width: { top: 1 }, color: this.colors.divider })

      // 中央悬浮：埋藏此刻
      Column({ space: 3 }) {
        Row() {
          Text('＋').fontSize(24).fontColor(Color.White)
        }
        .width(52)
        .height(52)
        .borderRadius(26)
        .justifyContent(FlexAlign.Center)
        .linearGradient({
          angle: 135,
          colors: [
            [this.colors.accent, 0.0],
            [this.colors.primary, 1.0]
          ]
        })
        .shadow({
          radius: 18,
          color: this.colors.accent + '99',  // 60% opacity
          offsetX: 0,
          offsetY: 0
        })

        Text('埋藏此刻')
          .fontSize(10)
          .fontColor(this.colors.accent)
      }
      .offset({ y: -14 })
      .onClick(() => {
        // 跳转到创建记忆页面
        router.pushUrl({ url: 'pages/CreateMemoryPage' });
      })
    }
    .width('100%')
  }
  
  /**
   * 处理底部导航跳转
   */
  private handleTabNavigation(index: number): void {
    switch (index) {
      case 0: // 首页 - 当前页面，不跳转
        break;
      case 1: // 探索 - 跳转到地图探索页面
        router.pushUrl({ url: 'pages/MapExplorePage' });
        break;
      case 3: // 消息 - 跳转到消息页面（暂时跳转到主题设置）
        router.pushUrl({ url: 'pages/ThemeSettingsPage' });
        break;
      case 4: // 我的 - 跳转到主题设置页面
        router.pushUrl({ url: 'pages/ThemeSettingsPage' });
        break;
    }
  }
}
