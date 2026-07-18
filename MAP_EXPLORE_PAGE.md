# 地图探索页面文档

## 概述

地图探索页面（MapExplorePage）是"时空回响"应用的核心页面之一，服务于"探索者"的闭环体验，让用户能直观发现周边的优质记忆。

## 页面交互流程

```
┌─────────────────────────────────────┐
│  1. 页面加载                         │
│     ├─ 初始化数据库                  │
│     ├─ 获取当前位置                  │
│     └─ 加载所有记忆数据              │
└─────────────────────────────────────┘
           ↓
┌─────────────────────────────────────┐
│  2. 记忆分类                         │
│     ├─ Epic记忆（金色标记）           │
│     ├─ 高互动记忆（感谢数>5）         │
│     └─ Common记忆（聚合显示）         │
└─────────────────────────────────────┘
           ↓
┌─────────────────────────────────────┐
│  3. 地图展示                         │
│     ├─ 底层热力图（蓝→红渐变）        │
│     ├─ 上层记忆标记                  │
│     └─ 时间轴筛选器                  │
└─────────────────────────────────────┘
           ↓
┌─────────────────────────────────────┐
│  4. 用户交互                         │
│     ├─ 点击Epic标记 → 详情页          │
│     ├─ 点击聚合标记 → 展开列表        │
│     └─ 滑动时间轴 → 筛选记忆          │
└─────────────────────────────────────┘
```

## 页面结构

### 1. 地图组件

```
┌─────────────────────────────────────┐
│                                     │
│         🗺️ 地图区域                 │
│                                     │
│    中心: 39.9042°N, 116.4074°E      │
│    缩放: 15                         │
│    Epic记忆: 12                     │
│    Common记忆: 45                   │
│                                     │
└─────────────────────────────────────┘
```

### 2. 双层热力图

#### 底层：记忆密度热力图

```
颜色渐变：蓝 → 红
强度计算：记忆数量 / 最大强度
半径范围：20px - 60px
透明度：0.3
```

**颜色映射表**：

| 强度 | 颜色 | 说明 |
|------|------|------|
| 0.0 | rgb(0, 128, 255) | 蓝色（低密度） |
| 0.5 | rgb(127, 128, 127) | 紫色（中密度） |
| 1.0 | rgb(255, 0, 0) | 红色（高密度） |

#### 上层：记忆标记层

```
Epic标记：✨ 金色闪烁光点
高互动标记：❤️ 红色心形
聚合标记：蓝色圆形 + 数字角标
```

### 3. 记忆展示逻辑

#### Epic类型记忆

```
触发条件：
  qualityRating.memoryType === MemoryType.EPIC
  OR interaction.thankCount > 5

显示方式：
  金色闪烁光点 ✨
  高互动标记显示感谢数
```

#### Common类型记忆

```
触发条件：
  qualityRating.memoryType === MemoryType.COMMON
  AND interaction.thankCount <= 5

显示方式：
  按网格聚合（约500米）
  显示数字角标
  点击展开具体列表
```

### 4. 时间轴筛选器

#### 手机版（底部）

```
┌─────────────────────────────────────┐
│  [去年今日] [疫情前] [最近一周]      │
│                                     │
│  5年前 ───────●────────── 现在      │
│                                     │
│         最近一年                     │
└─────────────────────────────────────┘
```

#### 平板/PC版（左侧边栏）

```
┌──────────────┐
│  时间筛选    │
│              │
│  [去年今日]  │
│  [疫情前]    │
│  [最近一周]  │
│  [最近一月]  │
│              │
│  现在        │
│  │           │
│  ●           │
│  │           │
│  5年前       │
│              │
│  最近一年    │
└──────────────┘
```

### 5. 快捷筛选标签

| 标签 | 时间范围 | 说明 |
|------|---------|------|
| 去年今日 | 去年今天±1天 | 纪念日回忆 |
| 疫情前 | 2020年以前 | 疫情前的记忆 |
| 最近一周 | 最近7天 | 最新记忆 |
| 最近一月 | 最近30天 | 近期记忆 |

## 核心功能实现

### 1. 记忆分类

```typescript
private categorizeMemories(): void {
  // Epic记忆
  this.epicMemories = this.filteredMemories.filter(memory => {
    return memory.qualityRating.memoryType === MemoryType.EPIC ||
           memory.interaction.thankCount > 5;
  });
  
  // Common记忆
  this.commonMemories = this.filteredMemories.filter(memory => {
    return memory.qualityRating.memoryType === MemoryType.COMMON &&
           memory.interaction.thankCount <= 5;
  });
  
  // 聚合Common记忆
  this.clusterCommonMemories();
}
```

### 2. 记忆聚合

```typescript
private clusterCommonMemories(): void {
  this.clusteredMemories = new Map();
  const gridSize = 0.005; // 约500米
  
  this.commonMemories.forEach(memory => {
    const gridKey = `${Math.floor(memory.location.latitude / gridSize)}_${Math.floor(memory.location.longitude / gridSize)}`;
    
    if (!this.clusteredMemories.has(gridKey)) {
      this.clusteredMemories.set(gridKey, []);
    }
    
    this.clusteredMemories.get(gridKey)!.push(memory);
  });
}
```

### 3. 时间筛选

```typescript
private onTimelineChange(position: number): void {
  this.timelinePosition = position;
  
  const now = Date.now();
  const oneYear = 365 * 24 * 60 * 60 * 1000;
  const yearsAgo = (100 - position) / 100 * 5;
  
  this.selectedTimeRange = {
    startTime: now - yearsAgo * oneYear,
    endTime: now,
    label: this.getTimeRangeLabel(yearsAgo)
  };
  
  this.applyTimeFilter();
}
```

### 4. 快捷筛选

```typescript
private onQuickFilter(filter: string): void {
  const now = Date.now();
  const oneYear = 365 * 24 * 60 * 60 * 1000;
  
  switch (filter) {
    case 'last_year_today':
      // 去年今日
      this.selectedTimeRange = {
        startTime: now - oneYear - 24 * 60 * 60 * 1000,
        endTime: now - oneYear + 24 * 60 * 60 * 1000,
        label: '去年今日'
      };
      break;
      
    case 'before_pandemic':
      // 疫情前
      const pandemicStart = new Date('2020-01-01').getTime();
      this.selectedTimeRange = {
        startTime: 0,
        endTime: pandemicStart,
        label: '疫情前'
      };
      break;
      
    case 'last_week':
      // 最近一周
      this.selectedTimeRange = {
        startTime: now - 7 * 24 * 60 * 60 * 1000,
        endTime: now,
        label: '最近一周'
      };
      break;
  }
  
  this.applyTimeFilter();
}
```

### 5. 坐标转换

```typescript
// 经度转X坐标
private lngToX(lng: number): number {
  return (lng - this.mapCenterLng + 0.01) / 0.02 * this.screenWidth;
}

// 纬度转Y坐标
private latToY(lat: number): number {
  return (this.mapCenterLat - lat + 0.01) / 0.02 * 600;
}
```

## 组件说明

### HeatmapLayer（热力图层）

**功能**：显示记忆密度热力图

**配置**：

```typescript
interface HeatmapConfig {
  gridSize: number;        // 网格大小（度）
  maxIntensity: number;    // 最大强度
  minRadius: number;       // 最小半径
  maxRadius: number;       // 最大半径
  opacity: number;         // 透明度
}

const DEFAULT_HEATMAP_CONFIG: HeatmapConfig = {
  gridSize: 0.005,        // 约500米
  maxIntensity: 10,       // 最多10个记忆为满强度
  minRadius: 20,
  maxRadius: 60,
  opacity: 0.3
};
```

### TimelineFilter（时间轴筛选器）

**功能**：筛选特定时间段的记忆

**手机版**：底部横向滑块

**平板/PC版**：左侧边栏垂直滑块

### MemoryMarker（记忆标记）

**EpicMarker**：金色闪烁光点

**HighInteractionMarker**：红色心形标记

**ClusterMarker**：蓝色圆形 + 数字角标

## 单元测试

### 测试用例

| 测试项 | 说明 |
|--------|------|
| testMemoryCategorization | 测试记忆分类 |
| testTimeFilter | 测试时间筛选 |
| testMemoryClustering | 测试记忆聚合 |
| testHeatmapConfig | 测试热力图配置 |
| testTimelineConfig | 测试时间轴配置 |
| testQuickFilter | 测试快捷筛选 |
| testCoordinateConversion | 测试坐标转换 |
| testIntensityColor | 测试强度颜色 |

### 运行测试

```bash
hvigorw test
```

## 性能优化

### 1. 数据聚合

- Common记忆按网格聚合，减少渲染数量
- 网格大小可配置（默认500米）

### 2. 按需加载

- 只加载当前时间范围内的记忆
- 滑动时间轴时动态更新

### 3. 渲染优化

- 热力图层使用透明度，避免遮挡
- 记忆标记层使用hitTestBehavior(Transparent)

## 设备适配

### 响应式布局

```typescript
private async initPage(): Promise<void> {
  this.screenWidth = DeviceAdapter.getScreenWidth();
  this.isTablet = this.screenWidth >= 600;
  
  // 根据设备类型选择不同的UI布局
  if (this.isTablet) {
    // 平板/PC：左侧边栏
  } else {
    // 手机：底部面板
  }
}
```

### 断点设置

| 设备类型 | 屏幕宽度 | 布局方式 |
|---------|---------|---------|
| 手机 | < 600px | 底部面板 |
| 平板 | ≥ 600px | 左侧边栏 |

## 后续优化

### 短期目标（P1）
- [ ] 集成真实的地图SDK（高德/华为地图）
- [ ] 实现地图缩放和拖动
- [ ] 添加地图定位功能
- [ ] 实现记忆标记的点击动画

### 中期目标（P2）
- [ ] 添加记忆预览卡片
- [ ] 实现记忆路径规划
- [ ] 添加AR导航模式
- [ ] 优化热力图渲染性能

### 长期目标（P3）
- [ ] 离线地图支持
- [ ] 多人协作地图
- [ ] 记忆推荐算法
- [ ] 社交分享功能

---

**文档版本**: v1.0  
**更新日期**: 2024-01-15
