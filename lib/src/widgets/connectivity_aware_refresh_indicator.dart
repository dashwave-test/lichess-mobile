import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lichess_mobile/src/network/connectivity.dart';
import 'package:lichess_mobile/src/utils/l10n_context.dart';
import 'package:lichess_mobile/src/widgets/feedback.dart';

/// A widget that wraps a [RefreshIndicator] and handles connectivity status.
/// 
/// When the device is offline, it shows a message instead of triggering the refresh.
/// This prevents unnecessary network requests and provides better user feedback.
class ConnectivityAwareRefreshIndicator extends ConsumerWidget {
  const ConnectivityAwareRefreshIndicator({
    super.key,
    required this.child,
    required this.onRefresh,
    this.edgeOffset = 0.0,
    this.refreshKey,
  });

  /// The widget below this widget in the tree.
  final Widget child;

  /// A function that's called when the user triggers a refresh.
  final Future<void> Function() onRefresh;

  /// The offset from the edge where the refresh indicator will appear.
  final double edgeOffset;

  /// An optional key for the refresh indicator.
  final GlobalKey<RefreshIndicatorState>? refreshKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connectivity = ref.watch(connectivityChangesProvider);

    return connectivity.whenIs(
      online: () => RefreshIndicator.adaptive(
        key: refreshKey,
        edgeOffset: edgeOffset,
        onRefresh: onRefresh,
        child: child,
      ),
      offline: () => Stack(
        children: [
          // Wrap the child in a NotificationListener to prevent the scroll
          // from triggering the refresh indicator when offline
          NotificationListener<ScrollNotification>(
            onNotification: (_) => true,
            child: child,
          ),
          // Show a message when the user tries to pull to refresh
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _OfflineRefreshMessage(),
          ),
        ],
      ),
    );
  }
}

class _OfflineRefreshMessage extends StatefulWidget {
  @override
  State<_OfflineRefreshMessage> createState() => _OfflineRefreshMessageState();
}

class _OfflineRefreshMessageState extends State<_OfflineRefreshMessage> {
  bool _showMessage = false;
  
  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        // Show message when user pulls down to refresh while offline
        if (notification is ScrollUpdateNotification && 
            notification.scrollDelta != null && 
            notification.scrollDelta! < -10.0 &&
            !_showMessage) {
          setState(() {
            _showMessage = true;
            // Hide the message after a delay
            Future.delayed(const Duration(seconds: 2), () {
              if (mounted) {
                setState(() {
                  _showMessage = false;
                });
              }
            });
          });
        }
        return false;
      },
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: _showMessage
            ? Container(
                padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
                color: Theme.of(context).colorScheme.errorContainer,
                width: double.infinity,
                child: Text(
                  context.l10n.noNetwork,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
              )
            : const SizedBox.shrink(),
      ),
    );
  }
}