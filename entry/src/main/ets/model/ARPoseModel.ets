/**
 * AR姿态数据模型
 * 存储埋藏者拍摄时的精确姿态信息
 */
export interface ARPoseData {
  /**
   * 位置信息
   */
  position: ARPosition;
  
  /**
   * 姿态角度（欧拉角）
   */
  orientation: AROrientation;
  
  /**
   * 特征点云数据（用于AR识别）
   */
  featurePoints?: ARFeaturePoint[];
  
  /**
   * 拍摄时间戳
   */
  capturedAt: number;
}

/**
 * AR位置信息
 */
export interface ARPosition {
  /**
   * 纬度
   */
  latitude: number;
  
  /**
   * 经度
   */
  longitude: number;
  
  /**
   * 海拔高度（米）
   */
  altitude: number;
  
  /**
   * 精度（米）
   */
  accuracy: number;
}

/**
 * AR姿态角度（欧拉角）
 */
export interface AROrientation {
  /**
   * 俯仰角（pitch）
   * 设备绕X轴旋转的角度
   * 范围：-180° ~ 180°
   * 正值：设备顶部向上抬起
   * 负值：设备顶部向下倾斜
   */
  pitch: number;
  
  /**
   * 翻滚角（roll）
   * 设备绕Y轴旋转的角度
   * 范围：-90° ~ 90°
   * 正值：设备向右倾斜
   * 负值：设备向左倾斜
   */
  roll: number;
  
  /**
   * 偏航角（yaw/azimuth）
   * 设备绕Z轴旋转的角度
   * 范围：0° ~ 360°
   * 0°：正北方向
   * 90°：正东方向
   * 180°：正南方向
   * 270°：正西方向
   */
  yaw: number;
}

/**
 * AR特征点
 */
export interface ARFeaturePoint {
  /**
   * 点ID
   */
  id: number;
  
  /**
   * X坐标（相对于屏幕）
   */
  x: number;
  
  /**
   * Y坐标（相对于屏幕）
   */
  y: number;
  
  /**
   * Z坐标（深度）
   */
  z: number;
  
  /**
   * 置信度（0-1）
   */
  confidence: number;
}

/**
 * 姿态偏差结果
 */
export interface PoseDeviation {
  /**
   * 位置偏差（米）
   */
  positionDeviation: number;
  
  /**
   * 角度偏差（度）
   */
  angleDeviation: number;
  
  /**
   * 是否达标
   * 位置偏差 < 0.5米 且 角度偏差 < 5°
   */
  isAligned: boolean;
  
  /**
   * 引导提示
   */
  guidance: PoseGuidance;
}

/**
 * 姿态引导提示
 */
export interface PoseGuidance {
  /**
   * 水平方向提示
   */
  horizontalDirection: 'left' | 'right' | 'ok';
  
  /**
   * 垂直方向提示
   */
  verticalDirection: 'up' | 'down' | 'ok';
  
  /**
   * 旋转方向提示
   */
  rotationDirection: 'clockwise' | 'counterclockwise' | 'ok';
  
  /**
   * 提示文本
   */
  text: string;
}

/**
 * AR对齐阈值配置接口
 */
export interface ARAlignmentThreshold {
  /**
   * 位置偏差阈值（米）
   */
  POSITION_THRESHOLD: number;
  
  /**
   * 角度偏差阈值（度）
   */
  ANGLE_THRESHOLD: number;
  
  /**
   * 对齐成功震动时长（毫秒）
   */
  VIBRATION_DURATION: number;
  
  /**
   * 引导提示更新间隔（毫秒）
   */
  GUIDANCE_UPDATE_INTERVAL: number;
}

/**
 * AR对齐阈值配置
 */
export const AR_ALIGNMENT_THRESHOLD: ARAlignmentThreshold = {
  POSITION_THRESHOLD: 0.5,
  ANGLE_THRESHOLD: 5.0,
  VIBRATION_DURATION: 300,
  GUIDANCE_UPDATE_INTERVAL: 500
};

/**
 * 创建默认AR姿态数据
 */
export function createDefaultARPoseData(): ARPoseData {
  const defaultPosition: ARPosition = {
    latitude: 0,
    longitude: 0,
    altitude: 0,
    accuracy: 0
  };
  
  const defaultOrientation: AROrientation = {
    pitch: 0,
    roll: 0,
    yaw: 0
  };
  
  const defaultPoseData: ARPoseData = {
    position: defaultPosition,
    orientation: defaultOrientation,
    capturedAt: Date.now()
  };
  
  return defaultPoseData;
}
