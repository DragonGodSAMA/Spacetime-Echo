import { EmotionType, EmotionAnalysisResult, ImageTagResult, ImageTagCategory } from './AIAnalysisResult';

/**
 * 语音特征数据
 */
interface VoiceFeatures {
  /**
   * 平均基频（Hz）
   */
  averagePitch: number;
  
  /**
   * 基频变化
   */
  pitchVariation: number;
  
  /**
   * 语速（音节/秒）
   */
  speakingRate: number;
  
  /**
   * 音量水平（0-1）
   */
  volumeLevel: number;
  
  /**
   * 音量变化
   */
  volumeVariation: number;
  
  /**
   * 停顿次数
   */
  pauseCount: number;
  
  /**
   * 时长（秒）
   */
  duration: number;
}

/**
 * 情绪真实性分析器
 * 分析用户情绪与场景的匹配度
 */
export class EmotionAnalyzer {
  /**
   * 分析语音情感
   * 使用华为ML Kit语音情感识别接口
   * @param voicePath 语音文件路径
   * @returns Promise<EmotionAnalysisResult> 情感分析结果
   */
  async analyzeVoiceEmotion(voicePath: string): Promise<EmotionAnalysisResult> {
    console.info(`[EmotionAnalyzer] Analyzing voice emotion: ${voicePath}`);
    
    try {
      // 步骤1：提取语音特征（语调、语速、音量等）
      const voiceFeatures = await this.extractVoiceFeatures(voicePath);
      
      // 步骤2：基于特征分析情感
      const emotionResult = this.analyzeEmotionFromFeatures(voiceFeatures);
      
      // TODO: 实际应用中，这里应该调用华为ML Kit语音情感识别API
      // const emotionRecognizer = await mlKit.createEmotionRecognizer();
      // const result = await emotionRecognizer.recognize(voicePath);
      // return this.convertMLKitResult(result);
      
      console.info(`[EmotionAnalyzer] Voice emotion: ${emotionResult.primaryEmotion}, intensity: ${emotionResult.intensity.toFixed(2)}`);
      return emotionResult;
      
    } catch (error) {
      console.error('[EmotionAnalyzer] Failed to analyze voice emotion, using fallback');
      return this.getMockVoiceEmotion();
    }
  }
  
  /**
   * 提取语音特征
   * @param voicePath 语音文件路径
   * @returns 语音特征数据
   */
  private async extractVoiceFeatures(voicePath: string): Promise<VoiceFeatures> {
    // TODO: 实际应用中，这里应该使用音频处理库提取特征
    // 1. 读取音频文件
    // 2. 计算基频（Fundamental Frequency）- 反映语调
    // 3. 计算语速（Speaking Rate）
    // 4. 计算音量变化（Volume Variation）
    // 5. 计算共振峰（Formants）- 反映情感色彩
    
    // 模拟特征提取
    return {
      averagePitch: 200 + Math.random() * 100, // 平均基频（Hz）
      pitchVariation: Math.random() * 50, // 基频变化
      speakingRate: 3 + Math.random() * 2, // 语速（音节/秒）
      volumeLevel: 0.5 + Math.random() * 0.3, // 音量水平（0-1）
      volumeVariation: Math.random() * 0.3, // 音量变化
      pauseCount: Math.floor(Math.random() * 10), // 停顿次数
      duration: 5 + Math.random() * 10 // 时长（秒）
    };
  }
  
  /**
   * 基于特征分析情感
   * @param features 语音特征
   * @returns 情感分析结果
   */
  private analyzeEmotionFromFeatures(features: VoiceFeatures): EmotionAnalysisResult {
    let primaryEmotion = EmotionType.NEUTRAL;
    let intensity = 0.5;
    const emotionKeywords: string[] = [];
    
    // 基频分析 - 高基频通常表示兴奋或紧张
    if (features.averagePitch > 250) {
      if (features.pitchVariation > 30) {
        primaryEmotion = EmotionType.JOY;
        emotionKeywords.push('兴奋', '开心');
      } else {
        primaryEmotion = EmotionType.SURPRISE;
        emotionKeywords.push('紧张', '激动');
      }
      intensity = 0.7 + (features.averagePitch - 250) / 200;
    } else if (features.averagePitch < 180) {
      primaryEmotion = EmotionType.SADNESS;
      emotionKeywords.push('低沉', '伤感');
      intensity = 0.6 + (180 - features.averagePitch) / 100;
    }
    
    // 语速分析 - 快语速表示兴奋，慢语速表示悲伤或平静
    if (features.speakingRate > 4.5 && primaryEmotion === EmotionType.NEUTRAL) {
      primaryEmotion = EmotionType.JOY;
      emotionKeywords.push('急切', '兴奋');
      intensity = 0.6;
    } else if (features.speakingRate < 3 && primaryEmotion === EmotionType.NEUTRAL) {
      primaryEmotion = EmotionType.NOSTALGIA;
      emotionKeywords.push('缓慢', '怀念');
      intensity = 0.5;
    }
    
    // 音量变化分析 - 大变化表示情感强烈
    if (features.volumeVariation > 0.2) {
      intensity = Math.min(1, intensity + 0.2);
    }
    
    // 停顿分析 - 多停顿表示思考或犹豫
    if (features.pauseCount > 5 && primaryEmotion === EmotionType.NEUTRAL) {
      primaryEmotion = EmotionType.NOSTALGIA;
      emotionKeywords.push('思考', '回忆');
      intensity = 0.55;
    }
    
    return {
      primaryEmotion,
      intensity: Math.min(1, intensity),
      confidence: 0.7 + Math.random() * 0.2,
      emotionKeywords
    };
  }
  
  /**
   * 分析文本情感
   * @param text 用户输入的文字
   * @returns EmotionAnalysisResult 情感分析结果
   */
  analyzeTextEmotion(text: string): EmotionAnalysisResult {
    console.info('[EmotionAnalyzer] Analyzing text emotion...');
    
    // 情绪关键词映射
    const emotionKeywords: Map<EmotionType, string[]> = new Map([
      [EmotionType.JOY, ['开心', '快乐', '高兴', '幸福', '喜悦', '愉快', '哈哈', '太棒了', '真好']],
      [EmotionType.SADNESS, ['难过', '伤心', '悲伤', '失落', '遗憾', '想念', '怀念', '不舍']],
      [EmotionType.NOSTALGIA, ['怀念', '回忆', '曾经', '那时', '往事', '记忆', '时光']],
      [EmotionType.WONDER, ['惊叹', '震撼', '壮观', '美丽', '太美了', '惊艳', '不可思议']],
      [EmotionType.SURPRISE, ['惊喜', '意外', '没想到', '竟然', '居然']],
      [EmotionType.NEUTRAL, ['今天', '这里', '看到', '来到', '记录']]
    ]);
    
    // 统计各情绪的匹配度
    const emotionScores: Map<EmotionType, number> = new Map();
    
    emotionKeywords.forEach((keywords: string[], emotion: EmotionType) => {
      let score = 0;
      for (const keyword of keywords) {
        if (text.includes(keyword)) {
          score += 1;
        }
      }
      emotionScores.set(emotion, score);
    });
    
    // 找出主要情绪
    let primaryEmotion = EmotionType.NEUTRAL;
    let maxScore = 0;
    
    emotionScores.forEach((score: number, emotion: EmotionType) => {
      if (score > maxScore) {
        maxScore = score;
        primaryEmotion = emotion;
      }
    });
    
    // 计算情绪强度
    let totalKeywords = 0;
    for (const keywords of emotionKeywords.values()) {
      totalKeywords += keywords.length;
    }
    const intensity = Math.min(1, maxScore / 5);
    
    // 提取情绪关键词
    const emotionKeywords_found: string[] = [];
    const keywords = emotionKeywords.get(primaryEmotion) || [];
    for (const keyword of keywords) {
      if (text.includes(keyword)) {
        emotionKeywords_found.push(keyword);
      }
    }
    
    return {
      primaryEmotion,
      intensity,
      confidence: intensity > 0 ? 0.8 : 0.5,
      emotionKeywords: emotionKeywords_found
    };
  }
  
  /**
   * 验证情绪与场景的匹配度
   * @param emotion 检测到的情绪
   * @param imageTags 图片标签
   * @returns number 匹配度分数（0-1）
   */
  validateEmotionSceneMatch(
    emotion: EmotionAnalysisResult,
    imageTags: ImageTagResult[]
  ): number {
    console.info('[EmotionAnalyzer] Validating emotion-scene match...');
    
    // 场景-情绪匹配规则
    const sceneEmotionRules: Map<string, EmotionType[]> = new Map([
      ['日落', [EmotionType.NOSTALGIA, EmotionType.SADNESS, EmotionType.WONDER]],
      ['日出', [EmotionType.JOY, EmotionType.WONDER, EmotionType.NEUTRAL]],
      ['海边', [EmotionType.JOY, EmotionType.WONDER, EmotionType.NOSTALGIA]],
      ['山顶', [EmotionType.WONDER, EmotionType.JOY, EmotionType.NEUTRAL]],
      ['夜晚', [EmotionType.NOSTALGIA, EmotionType.SADNESS, EmotionType.NEUTRAL]],
      ['雨天', [EmotionType.SADNESS, EmotionType.NOSTALGIA, EmotionType.NEUTRAL]]
    ]);
    
    // 检查场景标签
    for (const tag of imageTags) {
      const expectedEmotions = sceneEmotionRules.get(tag.tag);
      if (expectedEmotions) {
        // 检查情绪是否匹配场景
        if (expectedEmotions.includes(emotion.primaryEmotion)) {
          return 0.9; // 高度匹配
        }
        // 检查情绪是否与场景冲突
        const conflictEmotions = this.getConflictEmotions(tag.tag);
        if (conflictEmotions.includes(emotion.primaryEmotion)) {
          return 0.3; // 情绪与场景冲突
        }
      }
    }
    
    return 0.6; // 中等匹配
  }
  
  /**
   * 计算情感真实性分数
   * @param emotionResult 情感分析结果
   * @param sceneMatchScore 场景匹配分数
   * @returns number 情感真实性分数（0-1）
   */
  calculateEmotionScore(
    emotionResult: EmotionAnalysisResult,
    sceneMatchScore: number
  ): number {
    // 综合情绪强度和场景匹配度
    const score = emotionResult.intensity * 0.4 + sceneMatchScore * 0.6;
    return Math.min(1, Math.max(0, score));
  }
  
  /**
   * 生成情感建议
   * @param emotionScore 情感分数
   * @param emotion 情感分析结果
   * @param imageTags 图片标签
   * @returns string[] 建议列表
   */
  generateEmotionSuggestions(
    emotionScore: number,
    emotion: EmotionAnalysisResult,
    imageTags: ImageTagResult[]
  ): string[] {
    const suggestions: string[] = [];
    
    if (emotionScore < 0.4) {
      // 情感与场景不太匹配
      const sceneTag = this.getMainSceneTag(imageTags);
      if (sceneTag) {
        suggestions.push(`在这个${sceneTag}的场景下，可以尝试表达一些${this.getSuggestedEmotion(sceneTag)}的情绪哦~`);
      }
    } else if (emotionScore >= 0.7) {
      // 情感真实
      suggestions.push('情感表达很真实，能感受到你的用心！');
    }
    
    // 根据情绪类型给出建议
    if (emotion.primaryEmotion === EmotionType.NEUTRAL) {
      suggestions.push('可以尝试加入更多情感色彩，让记忆更生动~');
    }
    
    return suggestions;
  }
  
  /**
   * 获取冲突的情绪类型
   */
  private getConflictEmotions(scene: string): EmotionType[] {
    const conflictMap: Map<string, EmotionType[]> = new Map([
      ['日落', [EmotionType.JOY]], // 日落场景不适合过度欢快
      ['雨天', [EmotionType.JOY]], // 雨天不适合欢快
      ['夜晚', [EmotionType.JOY]]  // 夜晚不适合欢快
    ]);
    
    return conflictMap.get(scene) || [];
  }
  
  /**
   * 获取主要场景标签
   */
  private getMainSceneTag(imageTags: ImageTagResult[]): string | null {
    for (const tag of imageTags) {
      if (tag.category === ImageTagCategory.SCENE || tag.category === ImageTagCategory.TIME) {
        return tag.tag;
      }
    }
    return null;
  }
  
  /**
   * 获取建议的情绪
   */
  private getSuggestedEmotion(scene: string): string {
    const suggestionMap: Map<string, string> = new Map([
      ['日落', '怀念或惊叹'],
      ['日出', '喜悦或期待'],
      ['海边', '宁静或向往'],
      ['山顶', '自豪或震撼'],
      ['夜晚', '思念或平静'],
      ['雨天', '感伤或思考']
    ]);
    
    return suggestionMap.get(scene) || '真实';
  }
  
  /**
   * 获取模拟语音情感
   * TODO: 替换为真实的ML Kit调用
   */
  private getMockVoiceEmotion(): EmotionAnalysisResult {
    return {
      primaryEmotion: EmotionType.NOSTALGIA,
      intensity: 0.75,
      confidence: 0.85,
      emotionKeywords: ['怀念', '回忆']
    };
  }
}
