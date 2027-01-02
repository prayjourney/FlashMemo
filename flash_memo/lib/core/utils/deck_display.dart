import '../../data/models/deck_model.dart';
import '../../l10n/app_text.dart';

/// 内置单词本在数据库中保存的固定名称（不随界面语言变化，仅用于识别）
const String kFavoriteDeckName = '收藏单词本';
const String kExtensionDeckName = '扩展单词本';

/// 是否为收藏（星标）单词本
bool isFavoriteDeck(DeckModel deck) => deck.name == kFavoriteDeckName;

/// 是否为扩展词库单词本
bool isExtensionDeck(DeckModel deck) => deck.name == kExtensionDeckName;

/// 单词本显示名称：默认 / 收藏 / 扩展单词本按当前界面语言显示，其余使用用户命名
String deckDisplayName(DeckModel deck) {
  if (deck.isDefault) return tr('默认单词本');
  if (deck.name == kFavoriteDeckName) return tr('收藏单词本');
  if (deck.name == kExtensionDeckName) return tr('扩展单词本');
  if (deck.name == '我的单词本') return tr('我的单词本');
  return deck.name;
}

/// 内置单词本描述：数据库存的是中文，界面按当前语言显示
String deckDisplayDescription(DeckModel deck) {
  final desc = deck.description ?? '';
  if (desc.isEmpty) return desc;
  const builtIn = {
    '系统自动创建的默认单词本',
    '从内置词典自动导入的扩展词汇',
    '从词典或单词详情页收藏的单词',
    '手动添加的单词',
  };
  return builtIn.contains(desc) ? tr(desc) : desc;
}
