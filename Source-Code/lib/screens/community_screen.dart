import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key});

  static const List<String> categories = [
    'Support',
    'Encouragement',
    'Routines',
    'Self-Care',
    'Questions',
  ];

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final posts = appState.communityPosts;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Community')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, 96),
        children: [
          InfoCard(
            color: colorScheme.primaryContainer.withValues(alpha: 0.45),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.shield_outlined, color: colorScheme.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Community Guidelines: Be kind and respectful, protect family privacy, and avoid giving medical advice. Support one another with encouragement.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (posts.isEmpty)
            const EmptyStateView(
              icon: Icons.forum_outlined,
              title: 'No posts yet',
              message: 'Start a supportive conversation with other caregivers.',
            )
          else
            ...posts.map((post) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: InfoCard(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => _PostDetailScreen(postId: post.id)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Chip(label: Text(post.category), visualDensity: VisualDensity.compact),
                            const Spacer(),
                            if (post.moderationStatus == ModerationStatus.underReview)
                              Text('Under review', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: colorScheme.error)),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(post.title, style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(post.message, maxLines: 2, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          '${post.authorName} • ${DateFormat('MMM d, h:mm a').format(post.createdAt)}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () => context.read<AppState>().toggleSupport(post.id),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                child: Row(
                                  children: [
                                    Icon(post.supportedByMe ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                        size: 18, color: post.supportedByMe ? Colors.pink : colorScheme.onSurfaceVariant),
                                    const SizedBox(width: 4),
                                    Text('${post.supportCount} Support', style: Theme.of(context).textTheme.bodySmall),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Icon(Icons.chat_bubble_outline_rounded, size: 18, color: colorScheme.onSurfaceVariant),
                            const SizedBox(width: 4),
                            Text('${post.comments.length} Comments', style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ],
                    ),
                  ),
                )),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (_) => const _CreatePostSheet(),
        ),
        icon: const Icon(Icons.edit_outlined),
        label: const Text('New Post'),
      ),
    );
  }
}

class _PostDetailScreen extends StatefulWidget {
  final String postId;
  const _PostDetailScreen({required this.postId});

  @override
  State<_PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<_PostDetailScreen> {
  final _commentCtrl = TextEditingController();

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final post = appState.communityPosts.cast<CommunityPost?>().firstWhere((p) => p?.id == widget.postId, orElse: () => null);

    if (post == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyStateView(icon: Icons.forum_outlined, title: 'Post removed', message: 'This post is no longer available.'),
      );
    }

    final isOwnPost = appState.currentUser?.id == post.authorId;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Post Details'),
        actions: [
          if (isOwnPost)
            IconButton(
              tooltip: 'Delete post',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                final confirmed = await confirmActionDialog(
                  context,
                  title: 'Delete your post?',
                  message: 'This will remove your post from the local feed.',
                  confirmLabel: 'Delete',
                  isDestructive: true,
                );
                if (confirmed && context.mounted) {
                  await appState.deleteOwnPost(post.id);
                  if (context.mounted) Navigator.of(context).pop();
                }
              },
            )
          else
            IconButton(
              tooltip: 'Report post',
              icon: const Icon(Icons.flag_outlined),
              onPressed: post.reportedByMe
                  ? null
                  : () async {
                      final confirmed = await confirmActionDialog(
                        context,
                        title: 'Report this post?',
                        message: 'Flag this post for moderation review if it breaks community guidelines.',
                        confirmLabel: 'Report',
                        isDestructive: true,
                      );
                      if (confirmed) {
                        await appState.reportPost(post.id);
                      }
                    },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Chip(label: Text(post.category)),
          if (post.moderationStatus == ModerationStatus.underReview) ...[
            const SizedBox(height: AppSpacing.xs),
            Text('Status: Under moderation review', style: TextStyle(color: colorScheme.error)),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(post.title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'By ${post.authorName} • ${DateFormat('EEE, MMM d, y • h:mm a').format(post.createdAt)}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
          ),
          const Divider(height: AppSpacing.lg),
          Text(post.message, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: () => appState.toggleSupport(post.id),
                icon: Icon(post.supportedByMe ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: post.supportedByMe ? Colors.pink : null),
                label: Text('${post.supportCount} Support'),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text('${post.comments.length} comments', style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'Comments'),
          const SizedBox(height: AppSpacing.sm),
          if (post.comments.isEmpty)
            Text('No comments yet. Share a kind word.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant))
          else
            ...post.comments.map((c) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: InfoCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(c.authorName, style: const TextStyle(fontWeight: FontWeight.w600)),
                            const Spacer(),
                            Text(DateFormat('MMM d, h:mm a').format(c.createdAt), style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(c.message),
                      ],
                    ),
                  ),
                )),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _commentCtrl,
                  decoration: const InputDecoration(hintText: 'Write a supportive comment...'),
                  minLines: 1,
                  maxLines: 3,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              IconButton.filled(
                tooltip: 'Send comment',
                onPressed: () async {
                  final text = _commentCtrl.text.trim();
                  if (text.isEmpty) return;
                  await appState.addComment(post.id, text);
                  _commentCtrl.clear();
                },
                icon: const Icon(Icons.send_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CreatePostSheet extends StatefulWidget {
  const _CreatePostSheet();

  @override
  State<_CreatePostSheet> createState() => _CreatePostSheetState();
}

class _CreatePostSheetState extends State<_CreatePostSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();
  String _category = CommunityScreen.categories.first;
  bool _saving = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    await context.read<AppState>().addCommunityPost(
      title: _titleCtrl.text,
      message: _messageCtrl.text,
      category: _category,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.md + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Share with Community', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _titleCtrl,
                label: 'Title',
                validator: (v) => v == null || v.trim().isEmpty ? 'Please enter a title.' : null,
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: CommunityScreen.categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) { if (v != null) setState(() => _category = v); },
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _messageCtrl,
                label: 'Message',
                maxLines: 4,
                hint: 'Share encouragement or tips (avoid medical advice).',
                validator: (v) => v == null || v.trim().length < 5 ? 'Please write a short message.' : null,
              ),
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(label: 'Post', onPressed: _submit, isLoading: _saving),
            ],
          ),
        ),
      ),
    );
  }
}
