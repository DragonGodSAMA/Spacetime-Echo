import { EmotionType, EmotionAnalysisResult, ImageTagResult, ImageTagCategory } from './AIAnalysisResult';

/**
 * 情绪真实性分析器
 * 分析用户情绪与场景的匹配度
 */
export class EmotionAnalyzer {
  /**
   * 分析语音情感
   * 使用华为ML Kit语音情感识别接口（占位）
   * @param voicePath 语音文件路径
   * @returns Promise<EmotionAnalysisResult> 情感分析结果
   */
  async analyzeVoiceEmotion(voicePath: string): Promise<EmotionAnalysisResult> {
    console.info(`[EmotionAnalyzer] Analyzing voice emotion: ${voicePath}`);
    
    // TODO: 集成华为ML Kit语音情感识别API
    // 实际实现：
    // const emotionRecognizer = await mlKit.createEmotionRecognizer();
    // const result = await emotionRecognizer.recognize(voicePath);
    
    // 模拟返回情感分析结果
    return this.getMockVoiceEmotion();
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
