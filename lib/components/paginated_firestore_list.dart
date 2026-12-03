import 'package:cloud_firestore/cloud_firestore.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class PaginatedFirestoreList extends StatefulWidget {
  const PaginatedFirestoreList({
    super.key,
    required this.query,
    this.pageSize = 15,
    required this.itemBuilder,
    this.emptyBuilder,
    this.separatorWidget,
    this.padding,
  });

  final Query<Map<String, dynamic>> query;
  final int pageSize;
  final Widget Function(BuildContext context, QueryDocumentSnapshot doc)
      itemBuilder;
  final Widget Function(BuildContext context)? emptyBuilder;
  final Widget? separatorWidget;
  final EdgeInsets? padding;

  @override
  State<PaginatedFirestoreList> createState() => _PaginatedFirestoreListState();
}

class _PaginatedFirestoreListState extends State<PaginatedFirestoreList> {
  final List<QueryDocumentSnapshot> _allDocs = [];
  QueryDocumentSnapshot? _lastDoc;
  bool _isLoading = true;
  bool _hasMore = false;

  /// Future kept as state so FutureBuilder doesn't re-fire on every rebuild.
  late Future<void> _initialFuture;

  @override
  void initState() {
    super.initState();
    _initialFuture = _loadFirst();
  }

  Future<void> _loadFirst() async {
    final snap =
        await widget.query.limit(widget.pageSize).get();
    if (!mounted) return;
    setState(() {
      _allDocs
        ..clear()
        ..addAll(snap.docs);
      _lastDoc = snap.docs.isNotEmpty ? snap.docs.last : null;
      _hasMore = snap.docs.length == widget.pageSize;
      _isLoading = false;
    });
  }

  Future<void> _loadMore() async {
    if (_lastDoc == null || !_hasMore) return;
    setState(() => _isLoading = true);

    final snap = await widget.query
        .startAfterDocument(_lastDoc!)
        .limit(widget.pageSize)
        .get();

    if (!mounted) return;
    setState(() {
      _allDocs.addAll(snap.docs);
      _lastDoc = snap.docs.isNotEmpty ? snap.docs.last : _lastDoc;
      _hasMore = snap.docs.length == widget.pageSize;
      _isLoading = false;
    });
  }

  Widget _buildLoadMoreButton() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: OutlinedButton3D.icon(
          onPressed: _loadMore,
          icon: const Icon(Icons.expand_more_rounded,
              color: Color(0xFF007560)),
          label: Text(
            'Voir plus',
            style: GoogleFonts.outfit(
              color: const Color(0xFF007560),
              fontWeight: FontWeight.w600,
            ),
          ),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Color(0xFF007560)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initialFuture,
      builder: (context, snapshot) {
        // Initial load spinner
        if (snapshot.connectionState == ConnectionState.waiting &&
            _allDocs.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(
              color: Color(0xFF007560),
            ),
          );
        }

        // Error state
        if (snapshot.hasError) {
          return Center(child: Text('Erreur: ${snapshot.error}'));
        }

        // Empty state
        if (_allDocs.isEmpty) {
          return widget.emptyBuilder != null
              ? widget.emptyBuilder!(context)
              : const Center(child: Text('Aucun résultat'));
        }

        // Build the list
        final itemCount =
            _allDocs.length + (_hasMore ? 1 : 0) + (_isLoading ? 1 : 0);

        return ListView3D.separated(
          padding: widget.padding,
          itemCount: itemCount,
          separatorBuilder: (_, __) =>
              widget.separatorWidget ?? const SizedBox.shrink(),
          itemBuilder: (ctx, index) {
            // Loading spinner at bottom (during "load more")
            if (_isLoading && index == _allDocs.length) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: CircularProgressIndicator(
                    color: Color(0xFF007560),
                  ),
                ),
              );
            }

            // "Voir plus" button
            if (_hasMore && !_isLoading && index == _allDocs.length) {
              return _buildLoadMoreButton();
            }

            return widget.itemBuilder(ctx, _allDocs[index]);
          },
        );
      },
    );
  }
}
