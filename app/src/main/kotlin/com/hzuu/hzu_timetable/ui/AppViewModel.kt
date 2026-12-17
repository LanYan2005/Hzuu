package com.hzuu.hzu_timetable.ui

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.hzuu.hzu_timetable.data.model.AuthException
import com.hzuu.hzu_timetable.data.model.TimetableRepository
import com.hzuu.hzu_timetable.data.session.TimetableSession
import com.hzuu.hzu_timetable.data.store.CredentialStore
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

enum class AppScreen { Login, Campus }

data class AppUiState(
    val screen: AppScreen = AppScreen.Login,
    val campusTab: CampusTab = CampusTab.Home,
    val restoring: Boolean = true,
    val loginBusy: Boolean = false,
    val loginError: String? = null,
    val rememberedAccount: String = "",
    val rememberedPassword: String = "",
    val rememberCredentials: Boolean = true,
)

class AppViewModel(application: Application) : AndroidViewModel(application) {
    private val session = TimetableSession(application)
    private val credentialStore = CredentialStore(application)

    private val _state = MutableStateFlow(AppUiState())
    val state: StateFlow<AppUiState> = _state.asStateFlow()

    init {
        viewModelScope.launch {
            try {
                credentialStore.readCredentials()?.let { (account, password) ->
                    _state.update {
                        it.copy(
                            rememberedAccount = account,
                            rememberedPassword = password,
                            rememberCredentials = true,
                        )
                    }
                }
            } catch (_: Exception) {
                // ignore secure-storage failures
            }
            try {
                if (session.restoreSession()) {
                    _state.update {
                        it.copy(
                            screen = AppScreen.Campus,
                            campusTab = CampusTab.Home,
                            restoring = false,
                        )
                    }
                    return@launch
                }
            } catch (_: Exception) {
                // keep login available
            }
            _state.update { it.copy(restoring = false) }
        }
    }

    fun repository(): TimetableRepository = session

    fun updateRemember(value: Boolean) {
        _state.update { it.copy(rememberCredentials = value) }
    }

    fun signIn(account: String, password: String, captcha: String = "") {
        if (_state.value.loginBusy) return
        viewModelScope.launch {
            _state.update { it.copy(loginBusy = true, loginError = null) }
            try {
                if (_state.value.rememberCredentials) {
                    credentialStore.saveCredentials(account.trim(), password)
                } else {
                    credentialStore.clearCredentials()
                }
                session.signIn(account = account, password = password, captcha = captcha)
                _state.update {
                    it.copy(
                        loginBusy = false,
                        screen = AppScreen.Campus,
                        campusTab = CampusTab.Home,
                        rememberedAccount = if (it.rememberCredentials) account.trim() else "",
                        rememberedPassword = if (it.rememberCredentials) password else "",
                    )
                }
            } catch (e: AuthException) {
                _state.update { it.copy(loginBusy = false, loginError = e.message) }
            } catch (_: Exception) {
                _state.update {
                    it.copy(loginBusy = false, loginError = "登录服务暂时不可用，请稍后重试。")
                }
            }
        }
    }

    fun selectCampusTab(tab: CampusTab) {
        _state.update { it.copy(campusTab = tab) }
    }

    fun signOut() {
        session.clear()
        _state.update { it.copy(screen = AppScreen.Login, campusTab = CampusTab.Home) }
    }

    override fun onCleared() {
        session.dispose()
        super.onCleared()
    }
}
