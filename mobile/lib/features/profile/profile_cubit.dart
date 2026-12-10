import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/profile_models.dart';
import '../../data/repositories/profile_repository.dart';

enum ProfileStatus {
  initial,
  loading,
  loaded,
  loadFailed,
  saving,
  saved,
  saveFailed,
}

@immutable
class ProfileState {
  const ProfileState({
    this.status = ProfileStatus.initial,
    this.identity,
    this.travelerProfile,
    this.error,
  });

  final ProfileStatus status;
  final Identity? identity;
  final TravelerProfile? travelerProfile;
  final Object? error;

  bool get isSaving => status == ProfileStatus.saving;
}

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit(this._repository) : super(const ProfileState());

  final ProfileRepository _repository;

  Future<void> load() async {
    if (state.status == ProfileStatus.loading ||
        state.isSaving ||
        ((state.status == ProfileStatus.loaded ||
                state.status == ProfileStatus.saved) &&
            state.travelerProfile != null)) {
      return;
    }
    emit(
      ProfileState(
        status: ProfileStatus.loading,
        identity: state.identity,
        travelerProfile: state.travelerProfile,
      ),
    );
    try {
      final values = await Future.wait<Object>([
        _repository.getIdentity(),
        _repository.getTravelerProfile(),
      ]);
      emit(
        ProfileState(
          status: ProfileStatus.loaded,
          identity: values[0] as Identity,
          travelerProfile: values[1] as TravelerProfile,
        ),
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      emit(
        ProfileState(
          status: ProfileStatus.loadFailed,
          identity: state.identity,
          travelerProfile: state.travelerProfile,
          error: error,
        ),
      );
    }
  }

  void reset() => emit(const ProfileState());

  Future<void> updateTravelerProfile({
    required String fullName,
    required String? homeWilayaCode,
    required String homeCity,
    required String? phone,
    required String? dateOfBirth,
  }) async {
    if (state.isSaving) return;
    emit(
      ProfileState(
        status: ProfileStatus.saving,
        identity: state.identity,
        travelerProfile: state.travelerProfile,
      ),
    );
    try {
      final profile = await _repository.updateTravelerProfile(
        fullName: fullName,
        homeWilayaCode: homeWilayaCode,
        homeCity: homeCity,
        phone: phone,
        dateOfBirth: dateOfBirth,
      );
      emit(
        ProfileState(
          status: ProfileStatus.saved,
          identity: state.identity,
          travelerProfile: profile,
        ),
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      emit(
        ProfileState(
          status: ProfileStatus.saveFailed,
          identity: state.identity,
          travelerProfile: state.travelerProfile,
          error: error,
        ),
      );
    }
  }
}
