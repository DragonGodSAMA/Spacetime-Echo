import { MemoryType } from '../model/MemoryModel';

/**
 * AI分析结果
 * 包含匹配度、情感、独特性评分及建议
 */
export interface AIAnalysisResult {
  // 图文匹配度分数（0-1）
  matchScore: number;
  
  // 情感真实性分数（0-1）
  emotionScore: number;
  
  // 独特性分数（0-100）
  uniquenessScore: number;
  
  // AI质量评分（0-100）
  aiQualityScore: number;
  
  // 建议文字数组
  suggestions: string[];
  
  // 推荐的记忆类型
  recommendedType: MemoryType;
  
  // 图片标签列表
  imageTags: string[];
  
  // 检测到的情绪
  detectedEmotion: EmotionType;
  
  // 文本关键词
  keywords: string[];
  
  // 分析时间戳
  analyzedAt: number;
}

/**
 * 情绪类型枚举
 */
export enum EmotionType {
  JOY = 'joy',           // 喜悦
  SADNESS = 'sadness',   // 悲伤
  ANGER = 'anger',       // 愤怒
  FEAR = 'fear',         // 恐惧
  SURPRISE = 'surprise', // 惊讶
  NEUTRAL = 'neutral',   // 中性
  NOSTALGIA = 'nostalgia', // 怀念
  WONDER = 'wonder'      // 惊叹
}

/**
 * 图片标签检测结果
 */
export interface ImageTagResult {
  // 标签名称
  tag: string;
  
  // 置信度（0-1）
  confidence: number;
  
  // 标签类别
  category: ImageTagCategory;
}

/**
 * 图片标签类别
 */
export enum ImageTagCategory {
  TIME = 'time',         // 时间相关（日落、正午等）
  WEATHER = 'weather',   // 天气相关（晴天、雨天等）
  SCENE = 'scene',       // 场景相关（海边、山顶等）
  OBJECT = 'object',     // 物体相关（建筑、人物等）
  COLOR = 'color'        // 颜色相关（暖色调、冷色调等）
}

/**
 * 情感分析结果
 */
export interface EmotionAnalysisResult {
  // 主要情绪
  primaryEmotion: EmotionType;
  
  // 情绪强度（0-1）
  intensity: number;
  
  // 情绪置信度（0-1）
  confidence: number;
  
  // 情绪关键词
  emotionKeywords: string[];
}

/**
 * 文本相似度结果
 */
export interface TextSimilarityResult {
  // 相似文本ID
  memoryId: string;
  
  // 相似度分数（0-1）
  similarity: number;
  
  // 相似文本片段
  textSnippet: string;
}

/**
 * 独特性分析详情
 */
export interface UniquenessDetail {
  // 总分
  totalScore: number;
  
  // 感官描写得分
  sensoryScore: number;
  
  // 通用词扣分
  genericPenalty: number;
  
  // 相似度扣分
  similarityPenalty: number;
  
  // 检测到的感官描写类型
  sensoryTypes: string[];
  
  // 检测到的通用词
  genericWords: string[];
}

/**
 * AI分析配置
 */
export interface AIAnalysisConfig {
  // 是否启用图文匹配检测
  enableImageTextMatching: boolean;
  
  // 是否启用情绪分析
  enableEmotionAnalysis: boolean;
  
  // 是否启用独特性评分
  enableUniquenessScoring: boolean;
  
  // 附近记忆查询半径（米）
  nearbyRadius: number;
  
  // 图文匹配阈值
  matchThreshold: number;
  
  // 独特性阈值
  uniquenessThreshold: number;
}

/**
 * 默认AI分析配置
 */
export const DEFAULT_AI_CONFIG: AIAnalysisConfig = {
  enableImageTextMatching: true,
  enableEmotionAnalysis: true,
  enableUniquenessScoring: true,
  nearbyRadius: 500,
  matchThreshold: 0.6,
  uniquenessThreshold: 50
};
