import { 
  AROrientation, 
  ARPosition, 
  PoseDeviation, 
  PoseGuidance,
  AR_ALIGNMENT_THRESHOLD 
} from '../model/ARPoseModel';

/**
 * 姿态对齐计算工具
 * 计算当前设备姿态与目标姿态的偏差，生成引导提示
 */
export class PoseAlignmentCalculator {
  /**
   * 计算姿态偏差
   * @param currentOrientation 当前设备姿态
   * @param targetOrientation 目标姿态
   * @param currentPosition 当前位置（可选）
   * @param targetPosition 目标位置（可选）
   * @returns 姿态偏差结果
   */
  static calculateDeviation(
    currentOrientation: AROrientation,
    targetOrientation: AROrientation,
    currentPosition?: ARPosition,
    targetPosition?: ARPosition
  ): PoseDeviation {
    // 计算角度偏差
    const angleDeviation = PoseAlignmentCalculator.calculateAngleDeviation(currentOrientation, targetOrientation);
    
    // 计算位置偏差
    let positionDeviation = 0;
    if (currentPosition && targetPosition) {
      positionDeviation = PoseAlignmentCalculator.calculatePositionDeviation(currentPosition, targetPosition);
    }
    
    // 判断是否达标
    const isAligned = 
      positionDeviation < AR_ALIGNMENT_THRESHOLD.POSITION_THRESHOLD &&
      angleDeviation < AR_ALIGNMENT_THRESHOLD.ANGLE_THRESHOLD;
    
    // 生成引导提示
    const guidance = PoseAlignmentCalculator.generateGuidance(currentOrientation, targetOrientation);
    
    return {
      positionDeviation,
      angleDeviation,
      isAligned,
      guidance
    };
  }
  
  /**
   * 计算角度偏差
   */
  private static calculateAngleDeviation(
    current: AROrientation,
    target: AROrientation
  ): number {
    // 计算pitch偏差
    const pitchDiff = Math.abs(current.pitch - target.pitch);
    
    // 计算roll偏差
    const rollDiff = Math.abs(current.roll - target.roll);
    
    // 计算yaw偏差（需要处理0-360的循环）
    let yawDiff = Math.abs(current.yaw - target.yaw);
    if (yawDiff > 180) {
      yawDiff = 360 - yawDiff;
    }
    
    // 综合角度偏差（欧几里得距离）
    const totalDeviation = Math.sqrt(
      pitchDiff * pitchDiff + 
      rollDiff * rollDiff + 
      yawDiff * yawDiff
    );
    
    return totalDeviation;
  }
  
  /**
   * 计算位置偏差（使用Haversine公式）
   */
  private static calculatePositionDeviation(
    current: ARPosition,
    target: ARPosition
  ): number {
    const R = 6371000; // 地球半径（米）
    
    const lat1 = current.latitude * Math.PI / 180;
    const lat2 = target.latitude * Math.PI / 180;
    const deltaLat = (target.latitude - current.latitude) * Math.PI / 180;
    const deltaLng = (target.longitude - current.longitude) * Math.PI / 180;
    
    const a = Math.sin(deltaLat / 2) * Math.sin(deltaLat / 2) +
              Math.cos(lat1) * Math.cos(lat2) *
              Math.sin(deltaLng / 2) * Math.sin(deltaLng / 2);
    
    const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
    
    const distance = R * c;
    
    // 考虑高度差异
    const altitudeDiff = Math.abs(current.altitude - target.altitude);
    
    return Math.sqrt(distance * distance + altitudeDiff * altitudeDiff);
  }
  
  /**
   * 生成引导提示
   */
  private static generateGuidance(
    current: AROrientation,
    target: AROrientation
  ): PoseGuidance {
    // 计算各轴偏差
    const pitchDiff = target.pitch - current.pitch;
    const rollDiff = target.roll - current.roll;
    let yawDiff = target.yaw - current.yaw;
    
    // 处理yaw的循环
    if (yawDiff > 180) {
      yawDiff = yawDiff - 360;
    } else if (yawDiff < -180) {
      yawDiff = yawDiff + 360;
    }
    
    // 水平方向提示（基于yaw）
    let horizontalDirection: 'left' | 'right' | 'ok' = 'ok';
    if (Math.abs(yawDiff) > 3) {
      horizontalDirection = yawDiff > 0 ? 'right' : 'left';
    }
    
    // 垂直方向提示（基于pitch）
    let verticalDirection: 'up' | 'down' | 'ok' = 'ok';
    if (Math.abs(pitchDiff) > 3) {
      verticalDirection = pitchDiff > 0 ? 'up' : 'down';
    }
    
    // 旋转方向提示（基于roll）
    let rotationDirection: 'clockwise' | 'counterclockwise' | 'ok' = 'ok';
    if (Math.abs(rollDiff) > 3) {
      rotationDirection = rollDiff > 0 ? 'clockwise' : 'counterclockwise';
    }
    
    // 生成提示文本
    const text = PoseAlignmentCalculator.generateGuidanceText(horizontalDirection, verticalDirection, rotationDirection);
    
    return {
      horizontalDirection,
      verticalDirection,
      rotationDirection,
      text
    };
  }
  
  /**
   * 生成引导文本
   */
  private static generateGuidanceText(
    horizontal: 'left' | 'right' | 'ok',
    vertical: 'up' | 'down' | 'ok',
    rotation: 'clockwise' | 'counterclockwise' | 'ok'
  ): string {
    const hints: string[] = [];
    
    if (horizontal !== 'ok') {
      hints.push(horizontal === 'left' ? '请将手机向左转一点' : '请将手机向右转一点');
    }
    
    if (vertical !== 'ok') {
      hints.push(vertical === 'up' ? '再抬高一点' : '再放低一点');
    }
    
    if (rotation !== 'ok') {
      hints.push(rotation === 'clockwise' ? '顺时针旋转一点' : '逆时针旋转一点');
    }
    
    if (hints.length === 0) {
      return '对，就是这里！';
    }
    
    return hints.join('……') + '……';
  }
}
