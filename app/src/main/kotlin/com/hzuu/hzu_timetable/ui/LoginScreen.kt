package com.hzuu.hzu_timetable.ui

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Error
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.Visibility
import androidx.compose.material.icons.filled.VisibilityOff
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.hzuu.hzu_timetable.R
import com.hzuu.hzu_timetable.ui.theme.CampusColors
import com.hzuu.hzu_timetable.ui.theme.campusPalette

@Composable
fun LoginScreen(
    state: AppUiState,
    onRememberChange: (Boolean) -> Unit,
    onSignIn: (account: String, password: String) -> Unit,
) {
    var account by remember(state.rememberedAccount) { mutableStateOf(state.rememberedAccount) }
    var password by remember(state.rememberedPassword) { mutableStateOf(state.rememberedPassword) }
    var obscure by remember { mutableStateOf(true) }
    val c = campusPalette()
    val dark = c.isDark
    val paper = c.background
    val muted = c.muted
    val ink = c.ink
    val fieldBg = c.surfaceLow
    val outline = c.outlineVariant

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(paper),
    ) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 24.dp, vertical = 32.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Spacer(Modifier.height(36.dp))
            Image(
                // 用普通 PNG，勿用 adaptive mipmap/ic_launcher（Compose painterResource 会崩）。
                painter = painterResource(R.drawable.ic_launcher_source),
                contentDescription = "贺州学院课表",
                modifier = Modifier
                    .size(88.dp)
                    .clip(CircleShape),
            )
            Spacer(Modifier.height(16.dp))
            Text(
                text = "贺州学院",
                color = ink,
                style = MaterialTheme.typography.headlineMedium.copy(
                    fontWeight = FontWeight.Bold,
                    fontSize = 28.sp,
                    letterSpacing = (-0.25).sp,
                ),
            )
            Spacer(Modifier.height(8.dp))
            Text(
                text = "校园统一身份认证",
                color = muted,
                fontSize = 13.sp,
            )
            Spacer(Modifier.height(36.dp))

            Column(modifier = Modifier.fillMaxWidth()) {
                Text(
                    "校园账号",
                    color = ink,
                    fontWeight = FontWeight.SemiBold,
                    fontSize = 13.sp,
                )
                Spacer(Modifier.height(6.dp))
                OutlinedTextField(
                    value = account,
                    onValueChange = { account = it },
                    modifier = Modifier.fillMaxWidth(),
                    placeholder = { Text("请输入学号或校园账号", color = muted) },
                    singleLine = true,
                    leadingIcon = {
                        Icon(Icons.Filled.Person, null, tint = muted, modifier = Modifier.size(20.dp))
                    },
                    shape = RoundedCornerShape(12.dp),
                    keyboardOptions = KeyboardOptions(imeAction = ImeAction.Next),
                    colors = fieldColors(fieldBg, outline),
                )

                Spacer(Modifier.height(16.dp))
                Text(
                    "登录密码",
                    color = ink,
                    fontWeight = FontWeight.SemiBold,
                    fontSize = 13.sp,
                )
                Spacer(Modifier.height(6.dp))
                OutlinedTextField(
                    value = password,
                    onValueChange = { password = it },
                    modifier = Modifier.fillMaxWidth(),
                    placeholder = { Text("请输入统一认证密码", color = muted) },
                    singleLine = true,
                    leadingIcon = {
                        Icon(Icons.Filled.Lock, null, tint = muted, modifier = Modifier.size(20.dp))
                    },
                    trailingIcon = {
                        IconButton(onClick = { obscure = !obscure }) {
                            Icon(
                                imageVector = if (obscure) {
                                    Icons.Filled.Visibility
                                } else {
                                    Icons.Filled.VisibilityOff
                                },
                                contentDescription = if (obscure) "显示密码" else "隐藏密码",
                                tint = muted,
                            )
                        }
                    },
                    visualTransformation = if (obscure) {
                        PasswordVisualTransformation()
                    } else {
                        VisualTransformation.None
                    },
                    shape = RoundedCornerShape(12.dp),
                    keyboardOptions = KeyboardOptions(imeAction = ImeAction.Done),
                    keyboardActions = KeyboardActions(
                        onDone = { onSignIn(account, password) },
                    ),
                    colors = fieldColors(fieldBg, outline),
                )
            }

            Spacer(Modifier.height(12.dp))
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween,
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Switch(
                        checked = state.rememberCredentials,
                        onCheckedChange = onRememberChange,
                        colors = SwitchDefaults.colors(
                            checkedThumbColor = Color.White,
                            checkedTrackColor = c.primaryFill,
                            uncheckedThumbColor = Color.White,
                            uncheckedTrackColor = outline,
                        ),
                    )
                    Spacer(Modifier.width(4.dp))
                    Text("保持登录状态", color = muted, fontSize = 13.sp)
                }
            }

            Spacer(Modifier.height(20.dp))
            Button(
                onClick = { onSignIn(account, password) },
                enabled = !state.loginBusy,
                modifier = Modifier
                    .fillMaxWidth()
                    .height(52.dp),
                shape = RoundedCornerShape(12.dp),
                colors = ButtonDefaults.buttonColors(
                    containerColor = c.primaryFill,
                    contentColor = Color.White,
                ),
            ) {
                if (state.loginBusy) {
                    CircularProgressIndicator(
                        modifier = Modifier.size(18.dp),
                        color = Color.White,
                        strokeWidth = 2.dp,
                    )
                    Spacer(Modifier.width(10.dp))
                    Text("正在登录…", fontWeight = FontWeight.SemiBold)
                } else {
                    Text("登录校园平台", fontWeight = FontWeight.SemiBold, fontSize = 15.sp)
                }
            }

            state.loginError?.let { message ->
                Spacer(Modifier.height(16.dp))
                Surface(
                    color = c.danger.copy(alpha = 0.10f),
                    shape = RoundedCornerShape(12.dp),
                    modifier = Modifier.fillMaxWidth(),
                ) {
                    Row(
                        modifier = Modifier.padding(14.dp),
                        verticalAlignment = Alignment.Top,
                    ) {
                        Icon(
                            Icons.Filled.Error,
                            contentDescription = null,
                            tint = c.danger,
                            modifier = Modifier.size(19.dp),
                        )
                        Spacer(Modifier.width(9.dp))
                        Text(message, fontSize = 13.sp, lineHeight = 18.sp, color = ink)
                    }
                }
            }

            Spacer(Modifier.height(48.dp))
            Text(
                text = "贺州学院信息化办公室 · 统一身份认证",
                color = muted,
                fontSize = 11.sp,
                textAlign = TextAlign.Center,
                modifier = Modifier.fillMaxWidth(),
            )
            Spacer(Modifier.height(6.dp))
            Text(
                text = "问题反馈 QQ：3410310034",
                color = muted,
                fontSize = 11.sp,
                textAlign = TextAlign.Center,
                modifier = Modifier.fillMaxWidth(),
            )
            Spacer(Modifier.height(12.dp))
        }
    }
}

@Composable
private fun fieldColors(bg: Color, outline: Color): androidx.compose.material3.TextFieldColors {
    val c = campusPalette()
    return OutlinedTextFieldDefaults.colors(
        focusedContainerColor = bg,
        unfocusedContainerColor = bg,
        disabledContainerColor = bg,
        focusedBorderColor = c.primary,
        unfocusedBorderColor = outline,
        disabledBorderColor = outline,
        cursorColor = c.primary,
        focusedLeadingIconColor = c.primary,
    )
}
