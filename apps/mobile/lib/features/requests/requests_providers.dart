import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prismgo_api/prismgo_api.dart';

import '../../core/api.dart';
import '../tracking/trip_track.dart';

/// Which list to load: the signed-in user's own requests, or (HODs) the requests
/// waiting for approval, optionally filtered by status.
typedef RequestQuery = ({RequestScope scope, RequestStatus? status});

final requestsProvider = FutureProvider.autoDispose
    .family<List<RequestDto>, RequestQuery>((ref, q) async {
      final res = await ref
          .watch(apiProvider)
          .getRequestsApi()
          .requestsControllerList(scope: q.scope, status: q.status);
      return res.data ?? const [];
    });

final requestProvider = FutureProvider.autoDispose.family<RequestDto, String>((
  ref,
  id,
) async {
  final res = await ref
      .watch(apiProvider)
      .getRequestsApi()
      .requestsControllerGet(id: id);
  return res.data!;
});

/// Pending approvals for an HOD (used for the tab badge too).
const pendingApprovalsQuery = (
  scope: RequestScope.approvals,
  status: RequestStatus.pendingApproval,
);
const myRequestsQuery = (scope: RequestScope.mine, status: null);
const approvalsListQuery = (scope: RequestScope.approvals, status: null);

// The transport desk's lists.
const toAssignQuery = (scope: RequestScope.all, status: RequestStatus.approved);
const bookedQuery = (scope: RequestScope.all, status: RequestStatus.assigned);
const onRoadQuery = (scope: RequestScope.all, status: RequestStatus.inProgress);

bool isHod(MeDto? me) => me != null && me.roles.contains(Role.hod);

/// HODs only approve, whatever other roles they hold. The API refuses their
/// requests too.
bool canRequest(MeDto? me) =>
    me != null && me.roles.contains(Role.requester) && !isHod(me);

/// Whether this person assigns vehicles.
bool isTransport(MeDto? me) =>
    me != null &&
    (me.roles.contains(Role.transportManager) ||
        me.roles.contains(Role.superAdmin));

/// Which vehicles and drivers are free for a time window.
typedef AvailabilityQuery = ({DateTime from, DateTime to, num passengers});

final availabilityProvider = FutureProvider.autoDispose
    .family<AvailabilityDto, AvailabilityQuery>((ref, q) async {
      final res = await ref
          .watch(apiProvider)
          .getAssignmentsApi()
          .assignmentsControllerAvailability(
            from: q.from.toUtc(),
            to: q.to.toUtc(),
            passengers: q.passengers,
          );
      return res.data!;
    });

/// Request actions. Each returns the updated request and refreshes the lists.
class RequestActions {
  RequestActions(this._ref);

  final Ref _ref;

  RequestsApi get _api => _ref.read(apiProvider).getRequestsApi();

  Future<RequestDto> create(CreateRequestDto dto) =>
      _run(() => _api.requestsControllerCreate(createRequestDto: dto));

  Future<RequestDto> update(String id, UpdateRequestDto dto) =>
      _run(() => _api.requestsControllerUpdate(id: id, updateRequestDto: dto));

  Future<RequestDto> submit(String id) =>
      _run(() => _api.requestsControllerSubmit(id: id));

  Future<RequestDto> approve(String id, String? comment) => _run(
    () => _api.requestsControllerApprove(
      id: id,
      approveDto: ApproveDto(comment: comment),
    ),
  );

  Future<RequestDto> reject(String id, String comment) => _run(
    () => _api.requestsControllerReject(
      id: id,
      rejectDto: RejectDto(comment: comment),
    ),
  );

  Future<RequestDto> cancel(String id, String? reason) => _run(
    () => _api.requestsControllerCancel(
      id: id,
      cancelDto: CancelDto(reason: reason),
    ),
  );

  Future<RequestDto> assign(String id, String vehicleId, String driverId) =>
      _run(
        () => _ref
            .read(apiProvider)
            .getAssignmentsApi()
            .assignmentsControllerAssign(
              id: id,
              assignDto: AssignDto(vehicleId: vehicleId, driverId: driverId),
            ),
      );

  /// Only what changed is sent.
  Future<RequestDto> reassign(
    String tripId, {
    String? vehicleId,
    String? driverId,
  }) => _run(
    () => _ref
        .read(apiProvider)
        .getAssignmentsApi()
        .assignmentsControllerReassign(
          id: tripId,
          reassignDto: ReassignDto(vehicleId: vehicleId, driverId: driverId),
        ),
  );

  Future<RequestDto> start(String tripId) => _run(
    () => _ref.read(apiProvider).getLiveApi().liveControllerStart(id: tripId),
  );

  Future<RequestDto> end(String tripId) => _run(
    () => _ref.read(apiProvider).getLiveApi().liveControllerEnd(id: tripId),
  );

  Future<RequestDto> _run(Future<Response<RequestDto>> Function() call) async {
    final updated = (await call()).data!;
    refreshRequests(_ref, updated.id);
    // Don't wait for the socket: starting or ending a trip changes what its map says.
    final tripId = updated.trip?.id;
    if (tripId != null) {
      _ref.invalidate(liveFixProvider(tripId));
      _ref.invalidate(tripTrackProvider(tripId));
    }
    return updated;
  }
}

/// Invalidates every request list, and one request's detail when given.
void refreshRequests(Ref ref, [String? id]) {
  ref.invalidate(requestsProvider);
  ref.invalidate(availabilityProvider);
  if (id != null) ref.invalidate(requestProvider(id));
}

final requestActionsProvider = Provider<RequestActions>(RequestActions.new);
