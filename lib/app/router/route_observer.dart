import 'package:flutter/widgets.dart';

/// Route observer for screens that must know when they come back into view.
///
/// Home subscribes to it: after the rep opens a lesson or a material (pushed on
/// the root navigator) Home gets [RouteAware.didPopNext] and re-reads the
/// dashboard, so Continue Learning reflects what was just opened.
final RouteObserver<PageRoute<dynamic>> appRouteObserver =
    RouteObserver<PageRoute<dynamic>>();
