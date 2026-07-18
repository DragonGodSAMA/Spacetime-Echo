import image from '@ohos.multimedia.image';
import { MemoryModel, MemoryType } from '../model/MemoryModel';
import { MemoryDatabase } from '../database/MemoryDatabase';
import {
  AIAnalysisResult,
  AIAnalysisConfig,
  DEFAULT_AI_CONFIG,
  EmotionType,
  UniquenessDetail,
  ImageTagResult,
  EmotionAnalysisResult
} from './AIAnalysisResult';
import { ImageTextMatcher } from './ImageTextMatcher';
import { EmotionAnalyzer } from './EmotionAnalyzer';
import { UniquenessScorer } from './UniquenessScorer';

/**
 * 独特性分析结果接口
 */
interface UniquenessAnalysisResult {
  score: number;
  suggestions: string[];
}

/**
 * 位置信息接口
 */
export interface LocationInfo {
  latitude: number;
  longitude: number;
}

/**
 * 图文匹配结果接口
 */
interface ImageTextMatchResult {
  score: number;
  tags: ImageTagResult[];
  keywords: string[];
  suggestions: string[];
}

/**
 * 情绪分析结果接口（内部使用）
 */
interface InternalEmotionResult {
  score: number;
  emotion: EmotionType;
  suggestions: string[];
}

/**
 * AI分析上下文接口
 */
interface AIAnalysisContext {
  text: string;
  location: LocationInfo;
  existingMemories: MemoryModel[];
}

/**
 * AI内容分析引擎
 * 整合图文匹配、情绪分析、独特性评分功能
 */
export class AIContentAnalyzer {
  private imageTextMatcher: ImageTextMatcher;
  private emotionAnalyzer: EmotionAnalyzer;
  private uniquenessScorer: UniquenessScorer;
  private database: MemoryDatabase;
  private config: AIAnalysisConfig;
  
  /**
   * 构造函数
   * @param database 记忆数据库实例
   * @param config 分析配置
   */
  constructor(
    database: MemoryDatabase,
    config: AIAnalysisConfig = DEFAULT_AI_CONFIG
  ) {
    this.imageTextMatcher = new ImageTextMatcher();
    this.emotionAnalyzer = new EmotionAnalyzer();
    this.uniquenessScorer = new UniquenessScorer();
    this.database = database;
    this.config = config;
    
    console.info('[AIContentAnalyzer] Initialized');
  }
  
  /**
   * 分析记忆内容
   * @param pixelMap 图片PixelMap（可选）
   * @param text 文字描述
   * @param voicePath 语音路径（可选）
   * @param location 当前位置
   * @returns Promise<AIAnalysisResult> 分析结果
   */
  async analyzeContent(
    pixelMap: image.PixelMap | null,
    text: string,
    voicePath: string | null,
    location: LocationInfo
  ): Promise<AIAnalysisResult> {
    console.info('[AIContentAnalyzer] Starting content analysis...');
    
    const suggestions: string[] = [];
    let matchScore = 0.5;
    let emotionScore = 0.5;
    let uniquenessScore = 50;
    let imageTags: ImageTagResult[] = [];
    let detectedEmotion = EmotionType.NEUTRAL;
    let keywords: string[] = [];
    
    // 1. 图文匹配检测
    if (this.config.enableImageTextMatching && pixelMap) {
      const matchResult = await this.analyzeImageTextMatch(pixelMap, text);
      matchScore = matchResult.score;
      imageTags = matchResult.tags;
      keywords = matchResult.keywords;
      suggestions.push(...matchResult.suggestions);
    }
    
    // 2. 情绪真实性分析
    if (this.config.enableEmotionAnalysis) {
      const emotionResult = await this.analyzeEmotion(
        text,
        voicePath,
        imageTags
      );
      emotionScore = emotionResult.score;
      detectedEmotion = emotionResult.emotion;
      suggestions.push(...emotionResult.suggestions);
    }
    
    // 3. 独特性评分
    if (this.config.enableUniquenessScoring) {
      const uniquenessResult = await this.analyzeUniqueness(
        text,
        location
      );
      uniquenessScore = uniquenessResult.score;
      suggestions.push(...uniquenessResult.suggestions);
    }
    
    // 4. 综合评分
    const aiQualityScore = this.calculateOverallScore(
      matchScore,
      emotionScore,
      uniquenessScore
    );
    
    // 5. 确定记忆类型
    const recommendedType = this.determineMemoryType(
      aiQualityScore,
      uniquenessScore
    );
    
    // 6. 生成综合建议
    const finalSuggestions = this.generateFinalSuggestions(
      aiQualityScore,
      recommendedType,
      suggestions
    );
    
    console.info(`[AIContentAnalyzer] Analysis complete. Overall score: ${aiQualityScore}`);
    
    return {
      matchScore,
      emotionScore,
      uniquenessScore,
      aiQualityScore,
      suggestions: finalSuggestions,
      recommendedType,
      imageTags: imageTags.map(t => t.tag),
      detectedEmotion,
      keywords,
      analyzedAt: Date.now()
    };
  }
  
  /**
   * 分析图文匹配度
   */
  private async analyzeImageTextMatch(
    pixelMap: image.PixelMap,
    text: string
  ): Promise<ImageTextMatchResult> {
    // 检测图片标签
    const imageTags = await this.imageTextMatcher.detectImageTags(pixelMap);
    
    // 提取文本关键词
    const keywords = this.imageTextMatcher.extractKeywords(text);
    
    // 计算匹配度
    const score = this.imageTextMatcher.calculateMatchScore(imageTags, keywords);
    
    // 生成建议
    const suggestions = this.imageTextMatcher.generateMatchSuggestions(
      score,
      imageTags,
      keywords
    );
    
    const result: ImageTextMatchResult = { score: score, tags: imageTags, keywords: keywords, suggestions: suggestions };
    return result;
  }
  
  /**
   * 分析情绪真实性
   */
  private async analyzeEmotion(
    text: string,
    voicePath: string | null,
    imageTags: ImageTagResult[]
  ): Promise<InternalEmotionResult> {
    let emotionResult: EmotionAnalysisResult;
    
    // 优先使用语音情感分析
    if (voicePath) {
      emotionResult = await this.emotionAnalyzer.analyzeVoiceEmotion(voicePath);
    } else {
      // 否则使用文本情感分析
      emotionResult = this.emotionAnalyzer.analyzeTextEmotion(text);
    }
    
    // 验证情绪与场景的匹配度
    const sceneMatchScore = this.emotionAnalyzer.validateEmotionSceneMatch(
      emotionResult,
      imageTags
    );
    
    // 计算情感真实性分数
    const score = this.emotionAnalyzer.calculateEmotionScore(
      emotionResult,
      sceneMatchScore
    );
    
    // 生成建议
    const suggestions = this.emotionAnalyzer.generateEmotionSuggestions(
      score,
      emotionResult,
      imageTags
    );
    
    const result: InternalEmotionResult = {
      score: score,
      emotion: emotionResult.primaryEmotion,
      suggestions: suggestions
    };
    return result;
  }
  
  /**
   * 分析独特性
   */
  private async analyzeUniqueness(
    text: string,
    location: LocationInfo
  ): Promise<UniquenessAnalysisResult> {
    // 查询附近记忆
    const nearbyMemories = await this.database.queryNearbyMemories(
      location.latitude,
      location.longitude,
      this.config.nearbyRadius
    );
    
    // 计算独特性评分
    const uniquenessDetail = this.uniquenessScorer.calculateUniquenessScore(
      text,
      nearbyMemories
    );
    
    // 生成建议
    const suggestions = this.uniquenessScorer.generateUniquenessSuggestions(
      uniquenessDetail
    );
    
    const result: UniquenessAnalysisResult = {
      score: uniquenessDetail.totalScore,
      suggestions: suggestions
    };
    return result;
  }
  
  /**
   * 计算综合评分
   */
  private calculateOverallScore(
    matchScore: number,
    emotionScore: number,
    uniquenessScore: number
  ): number {
    // 权重分配
    const matchWeight = 0.3;
    const emotionWeight = 0.3;
    const uniquenessWeight = 0.4;
    
    // 归一化独特性分数（0-100 -> 0-1）
    const normalizedUniqueness = uniquenessScore / 100;
    
    // 加权平均
    const overallScore = 
      matchScore * matchWeight +
      emotionScore * emotionWeight +
      normalizedUniqueness * uniquenessWeight;
    
    // 转换为0-100分数
    return Math.round(overallScore * 100);
  }
  
  /**
   * 确定记忆类型
   */
  private determineMemoryType(
    aiQualityScore: number,
    uniquenessScore: number
  ): MemoryType {
    // 综合AI评分和独特性评分
    const combinedScore = (aiQualityScore + uniquenessScore) / 2;
    
    if (combinedScore >= 70) {
      return MemoryType.EPIC;
    } else if (combinedScore >= 45) {
      return MemoryType.COMMON;
    } else {
      return MemoryType.PENDING;
    }
  }
  
  /**
   * 生成最终建议
   */
  private generateFinalSuggestions(
    aiQualityScore: number,
    recommendedType: MemoryType,
    rawSuggestions: string[]
  ): string[] {
    const finalSuggestions: string[] = [];
    
    // 添加主要建议（最多3条）
    finalSuggestions.push(...rawSuggestions.slice(0, 3));
    
    // 根据综合评分添加鼓励或改进建议
    if (aiQualityScore >= 80 && recommendedType === MemoryType.EPIC) {
      finalSuggestions.push('🌟 这是一段很棒的记忆，值得被更多人看到！');
    } else if (aiQualityScore < 50) {
      finalSuggestions.push('💡 再丰富一下内容，这段记忆会更珍贵哦~');
    }
    
    return finalSuggestions;
  }
  
  /**
   * 快速分析（仅分析独特性）
   * 用于实时反馈，不包含图片和语音分析
   * @param text 文字描述
   * @param location 当前位置
   * @returns Promise<UniquenessDetail> 独特性详情
   */
  async quickAnalyze(
    text: string,
    location: LocationInfo
  ): Promise<UniquenessDetail> {
    console.info('[AIContentAnalyzer] Quick analysis...');
    
    // 查询附近记忆
    const nearbyMemories = await this.database.queryNearbyMemories(
      location.latitude,
      location.longitude,
      this.config.nearbyRadius
    );
    
    // 计算独特性评分
    return this.uniquenessScorer.calculateUniquenessScore(text, nearbyMemories);
  }
  
  /**
   * 更新配置
   */
  updateConfig(newConfig: Partial<AIAnalysisConfig>): void {
    if (newConfig.enableImageTextMatching !== undefined) {
      this.config.enableImageTextMatching = newConfig.enableImageTextMatching;
    }
    if (newConfig.enableEmotionAnalysis !== undefined) {
      this.config.enableEmotionAnalysis = newConfig.enableEmotionAnalysis;
    }
    if (newConfig.enableUniquenessScoring !== undefined) {
      this.config.enableUniquenessScoring = newConfig.enableUniquenessScoring;
    }
    if (newConfig.nearbyRadius !== undefined) {
      this.config.nearbyRadius = newConfig.nearbyRadius;
    }
    if (newConfig.matchThreshold !== undefined) {
      this.config.matchThreshold = newConfig.matchThreshold;
    }
    if (newConfig.uniquenessThreshold !== undefined) {
      this.config.uniquenessThreshold = newConfig.uniquenessThreshold;
    }
    console.info('[AIContentAnalyzer] Config updated');
  }
  
  /**
   * 获取当前配置
   */
  getConfig(): AIAnalysisConfig {
    const configCopy: AIAnalysisConfig = {
      enableImageTextMatching: this.config.enableImageTextMatching,
      enableEmotionAnalysis: this.config.enableEmotionAnalysis,
      enableUniquenessScoring: this.config.enableUniquenessScoring,
      nearbyRadius: this.config.nearbyRadius,
      matchThreshold: this.config.matchThreshold,
      uniquenessThreshold: this.config.uniquenessThreshold
    };
    return configCopy;
  }
}
