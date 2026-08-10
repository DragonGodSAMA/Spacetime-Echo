import { vibrator } from '@kit.SensorServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { EmotionType } from '../ai/AIAnalysisResult';
import { TTSManager } from '../components/ARGuidanceHint';

/**
 * 反馈类型
 */
export enum FeedbackType {
  /**
   * 埋藏成功 - 强震动 + 粒子动效 + 人格化语音
   */
  BURY_SUCCESS = 'BURY_SUCCESS',
  
  /**
   * 发现记忆 - 急促短振 + 画面叠加
   */
  DISCOVER_MEMORY = 'DISCOVER_MEMORY',
  
  /**
   * 视角对齐 - 中等震动 + 引导提示
   */
  ALIGN_SUCCESS = 'ALIGN_SUCCESS',
  
  /**
   * 地理围栏触发 - 短促震动
   */
  GEOFENCE_TRIGGER = 'GEOFENCE_TRIGGER',
  
  /**
   * 点亮共鸣 - 心跳震动
   */
  RESONANCE = 'RESONANCE'
}

/**
 * 震动模式
 */
interface VibrationPattern {
  /**
   * 震动时长（毫秒）
   */
  duration: number;
  
  /**
   * 震动强度（0-100）
   */
  intensity: number;
  
  /**
   * 震动模式（数组：[震动, 停止, 震动, ...]）
   */
  pattern?: number[];
}

/**
 * 人格化语音文本
 */
interface PersonalityVoice {
  /**
   * 语音文本
   */
  text: string;
  
  /**
   * 语速（0.5-2.0）
   */
  speed: number;
  
  /**
   * 音调（0.5-2.0）
   */
  pitch: number;
}

/**
 * 仪式感反馈管理器
 * 负责处理埋藏、发现等关键时刻的多模态反馈
 */
export class RitualFeedbackManager {
  private static instance: RitualFeedbackManager | null = null;
  
  private constructor() {}
  
  /**
   * 获取单例实例
   */
  static getInstance(): RitualFeedbackManager {
    if (!RitualFeedbackManager.instance) {
      RitualFeedbackManager.instance = new RitualFeedbackManager();
    }
    return RitualFeedbackManager.instance;
  }
  
  /**
   * 触发埋藏成功反馈
   * @param emotion 情感类型（影响语音语调）
   */
  async triggerBurySuccessFeedback(emotion: EmotionType = EmotionType.NEUTRAL): Promise<void> {
    console.info('[RitualFeedbackManager] Triggering bury success feedback');
    
    // 1. 强震动（长振）
    await this.triggerVibration({
      duration: 500,
      intensity: 80,
      pattern: [100, 50, 100, 50, 200] // 震动模式：短-短-长
    });
    
    // 2. 粒子动效（通过回调通知UI层）
    // 实际应用中，这里应该触发粒子动画组件
    
    // 3. 人格化语音
    const voice = this.getPersonalityVoice(FeedbackType.BURY_SUCCESS, emotion);
    await this.speakPersonalityVoice(voice);
    
    console.info('[RitualFeedbackManager] Bury success feedback completed');
  }
  
  /**
   * 触发发现记忆反馈
   */
  async triggerDiscoverMemoryFeedback(): Promise<void> {
    console.info('[RitualFeedbackManager] Triggering discover memory feedback');
    
    // 急促短振
    await this.triggerVibration({
      duration: 200,
      intensity: 70,
      pattern: [50, 30, 50, 30, 50]
    });
    
    // 语音提示
    const voice = this.getPersonalityVoice(FeedbackType.DISCOVER_MEMORY);
    await this.speakPersonalityVoice(voice);
  }
  
  /**
   * 触发视角对齐反馈
   */
  async triggerAlignSuccessFeedback(): Promise<void> {
    console.info('[RitualFeedbackManager] Triggering align success feedback');
    
    // 中等震动
    await this.triggerVibration({
      duration: 300,
      intensity: 60
    });
    
    // 语音提示
    const voice = this.getPersonalityVoice(FeedbackType.ALIGN_SUCCESS);
    await this.speakPersonalityVoice(voice);
  }
  
  /**
   * 触发地理围栏反馈
   */
  async triggerGeofenceFeedback(): Promise<void> {
    console.info('[RitualFeedbackManager] Triggering geofence feedback');
    
    // 短促震动
    await this.triggerVibration({
      duration: 100,
      intensity: 50
    });
  }
  
  /**
   * 触发点亮共鸣反馈
   */
  async triggerResonanceFeedback(): Promise<void> {
    console.info('[RitualFeedbackManager] Triggering resonance feedback');
    
    // 心跳震动模式
    await this.triggerVibration({
      duration: 600,
      intensity: 60,
      pattern: [100, 50, 150, 300] // 心跳：咚-咚
    });
  }
  
  /**
   * 触发震动
   * @param pattern 震动模式
   */
  private async triggerVibration(pattern: VibrationPattern): Promise<void> {
    try {
      // 检查震动权限
      // 注意：权限检查应在调用前完成
      
      if (pattern.pattern) {
        // 使用震动模式
        // TODO: HarmonyOS vibrator API目前不支持pattern模式
        // 实际应用中需要手动实现pattern循环
        for (let i = 0; i < pattern.pattern.length; i += 2) {
          const duration = pattern.pattern[i];
          await vibrator.startVibration({
            type: 'time',
            duration: duration
          });
          
          if (i + 1 < pattern.pattern.length) {
            const delay = pattern.pattern[i + 1];
            await this.delay(delay);
          }
        }
      } else {
        // 单次震动
        await vibrator.startVibration({
          type: 'time',
          duration: pattern.duration
        });
      }
      
      console.info(`[RitualFeedbackManager] Vibration triggered: duration=${pattern.duration}ms`);
      
    } catch (error) {
      const err = error as BusinessError;
      console.error(`[RitualFeedbackManager] Failed to trigger vibration: ${err.message}`);
    }
  }
  
  /**
   * 获取人格化语音
   * @param type 反馈类型
   * @param emotion 情感类型
   * @returns 人格化语音配置
   */
  private getPersonalityVoice(type: FeedbackType, emotion: EmotionType = EmotionType.NEUTRAL): PersonalityVoice {
    let text = '';
    let speed = 1.0;
    let pitch = 1.0;
    
    switch (type) {
      case FeedbackType.BURY_SUCCESS:
        text = this.getBurySuccessVoiceText(emotion);
        speed = this.getVoiceSpeedByEmotion(emotion);
        pitch = this.getVoicePitchByEmotion(emotion);
        break;
        
      case FeedbackType.DISCOVER_MEMORY:
        text = '太棒了！你已找到埋藏者的视角';
        speed = 1.1;
        pitch = 1.1;
        break;
        
      case FeedbackType.ALIGN_SUCCESS:
        text = '请将手机调整到目标姿态，跟随引导提示';
        speed = 1.0;
        pitch = 1.0;
        break;
        
      case FeedbackType.GEOFENCE_TRIGGER:
        text = '附近有记忆在呼唤你';
        speed = 1.0;
        pitch = 1.0;
        break;
        
      case FeedbackType.RESONANCE:
        text = '有人在时空里呼应了你的回声';
        speed = 0.9;
        pitch = 1.0;
        break;
    }
    
    return { text, speed, pitch };
  }
  
  /**
   * 获取埋藏成功的语音文本
   */
  private getBurySuccessVoiceText(emotion: EmotionType): string {
    const voiceTexts: Record<EmotionType, string[]> = {
      [EmotionType.JOY]: [
        '你的快乐已埋下，会有人在时光里找到它',
        '这份喜悦将穿越时空，等待被发现',
        '美好的记忆已安放，期待与未来的相遇'
      ],
      [EmotionType.SADNESS]: [
        '你的忧伤已埋下，时光会温柔以待',
        '这份思念将穿越时空，寻找共鸣',
        '记忆已安放，愿有人能读懂你的心'
      ],
      [EmotionType.NOSTALGIA]: [
        '你的怀念已埋下，岁月会铭记这一刻',
        '这份回忆将穿越时空，等待重逢',
        '记忆已安放，时光会带来答案'
      ],
      [EmotionType.SURPRISE]: [
        '你的惊喜已埋下，未来会再次相遇',
        '这份激动将穿越时空，等待被发现',
        '记忆已安放，期待惊喜的延续'
      ],
      [EmotionType.NEUTRAL]: [
        '你的记忆已埋下，会有人在时光里找到它',
        '这份记忆将穿越时空，等待被发现',
        '记忆已安放，期待与未来的相遇'
      ]
    };
    
    const texts = voiceTexts[emotion] || voiceTexts[EmotionType.NEUTRAL];
    const randomIndex = Math.floor(Math.random() * texts.length);
    return texts[randomIndex];
  }
  
  /**
   * 根据情感获取语速
   */
  private getVoiceSpeedByEmotion(emotion: EmotionType): number {
    switch (emotion) {
      case EmotionType.JOY:
      case EmotionType.SURPRISE:
        return 1.1; // 稍快
      case EmotionType.SADNESS:
      case EmotionType.NOSTALGIA:
        return 0.9; // 稍慢
      default:
        return 1.0;
    }
  }
  
  /**
   * 根据情感获取音调
   */
  private getVoicePitchByEmotion(emotion: EmotionType): number {
    switch (emotion) {
      case EmotionType.JOY:
        return 1.2; // 较高
      case EmotionType.SADNESS:
        return 0.9; // 较低
      case EmotionType.NOSTALGIA:
        return 1.0; // 中等
      case EmotionType.SURPRISE:
        return 1.3; // 最高
      default:
        return 1.0;
    }
  }
  
  /**
   * 播报人格化语音
   * @param voice 语音配置
   */
  private async speakPersonalityVoice(voice: PersonalityVoice): Promise<void> {
    console.info(`[RitualFeedbackManager] Speaking: "${voice.text}" (speed=${voice.speed}, pitch=${voice.pitch})`);
    
    // 使用TTSManager播报（当前版本不支持语速和音调控制，仅播报文本）
    const ttsManager = new TTSManager();
    await ttsManager.initialize();
    ttsManager.speak(voice.text);
  }
  
  /**
   * 延迟函数
   */
  private delay(ms: number): Promise<void> {
    return new Promise(resolve => setTimeout(resolve, ms));
  }
  
  /**
   * 触发自定义反馈
   * @param type 反馈类型
   * @param customText 自定义语音文本
   */
  async triggerCustomFeedback(type: FeedbackType, customText?: string): Promise<void> {
    console.info(`[RitualFeedbackManager] Triggering custom feedback: ${type}`);
    
    // 根据类型触发震动
    switch (type) {
      case FeedbackType.BURY_SUCCESS:
        await this.triggerBurySuccessFeedback();
        break;
      case FeedbackType.DISCOVER_MEMORY:
        await this.triggerDiscoverMemoryFeedback();
        break;
      case FeedbackType.ALIGN_SUCCESS:
        await this.triggerAlignSuccessFeedback();
        break;
      case FeedbackType.GEOFENCE_TRIGGER:
        await this.triggerGeofenceFeedback();
        break;
      case FeedbackType.RESONANCE:
        await this.triggerResonanceFeedback();
        break;
    }
    
    // 播报自定义语音
    if (customText) {
      await this.speakPersonalityVoice({
        text: customText,
        speed: 1.0,
        pitch: 1.0
      });
    }
  }
}
