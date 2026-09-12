import 'package:chronoshifts/features/settings/domain/repositories/settings_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SubVisibilityCubit extends Cubit<bool> {
  SubVisibilityCubit(this._repository) : super(false);

  final SettingsRepository _repository;

  Future<void> load() async {
    emit(await _repository.readHideSub());
  }

  Future<void> setHidden({required bool hidden}) async {
    emit(hidden);
    await _repository.saveHideSub(hidden: hidden);
  }
}
