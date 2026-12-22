package com.hzuu.hzu_timetable.ui

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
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
import androidx.compose.material3.AlertDialog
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
import androidx.compose.material3.TextButton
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
import com.hzuu.hzu_timetable.R
import com.hzuu.hzu_timetable.ui.theme.CampusMonoFont
import com.hzuu.hzu_timetable.ui.theme.campusPalette

/** Stitch `_5` / `_10` 登录页 */
@Composable
fun LoginScreen(
    state: AppUiState,
    onRememberChange: (Boolean) -> Unit,
    onSignIn: (account: String, password: String) -> Unit,
) {
    var account by remember(state.rememberedAccount) { mutableStateOf(state.rememberedAccount) }
    var password by remember(state.rememberedPassword) { mutableStateOf(state.rememberedPassword) }
    var obscure by remember { mutableStateOf(true) }
    var showForgot by remember { mutableStateOf(false) }
    val c = campusPalette()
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
                painter = painterResource(R.drawable.ic_launcher_source),
                contentDescription = "贺州学院",
                modifier = Modifier
                    .size(88.dp)
                    .clip(CircleShape),
            )
            Spacer(Modifier.height(16.dp))
            Text(
                text = "贺州学院",
                color = ink,
                style = MaterialTheme.typography.displayLarge,
            )
            Spacer(Modifier.height(8.dp))
            Text(
                text = "统一身份认证 · 课表、考务与成绩一站式查询",
                color = muted,
                style = MaterialTheme.typography.bodyMedium,
                textAlign = TextAlign.Center,
                modifier = Modifier.fillMaxWidth(),
            )
            Spacer(Modifier.height(36.dp))

            Column(modifier = Modifier.fillMaxWidth()) {
                Text(
                    "学号 / 工号",
                    color = ink,
                    style = MaterialTheme.typography.labelLarge,
                )
                Spacer(Modifier.height(6.dp))
                OutlinedTextField(
                    value = account,
                    onValueChange = { account = it },
                    modifier = Modifier.fillMaxWidth(),
                    placeholder = { Text("请输入学号", color = muted) },
                    singleLine = true,
                    textStyle = MaterialTheme.typography.bodyMedium.copy(fontFamily = CampusMonoFont),
                    leadingIcon = {
                        Icon(Icons.Filled.Person, null, tint = muted, modifier = Modifier.size(20.dp))
                    },
                    shape = RoundedCornerShape(12.dp),
                    colors = fieldColors(fieldBg, outline),
                    keyboardOptions = KeyboardOptions(imeAction = ImeAction.Next),
                )

                Spacer(Modifier.height(16.dp))
                Text(
                    "登录密码",
                    color = ink,
                    style = MaterialTheme.typography.labelLarge,
                )
                Spacer(Modifier.height(6.dp))
                OutlinedTextField(
                    value = password,
                    onValueChange = { password = it },
                    modifier = Modifier.fillMaxWidth(),
                    placeholder = { Text("请输入统一认证密码", color = muted) },
                    singleLine = true,
                    visualTransformation = if (obscure) {
                        PasswordVisualTransformation()
                    } else {
                        VisualTransformation.None
                    },
                    leadingIcon = {
                        Icon(Icons.Filled.Lock, null, tint = muted, modifier = Modifier.size(20.dp))
                    },
                    trailingIcon = {
                        IconButton(onClick = { obscure = !obscure }) {
                            Icon(
                                imageVector = if (obscure) Icons.Filled.Visibility else Icons.Filled.VisibilityOff,
                                contentDescription = if (obscure) "显示密码" else "隐藏密码",
                                tint = muted,
                            )
                        }
                    },
                    shape = RoundedCornerShape(12.dp),
                    colors = fieldColors(fieldBg, outline),
                    keyboardOptions = KeyboardOptions(imeAction = ImeAction.Done),
                    keyboardActions = KeyboardActions(
                        onDone = { onSignIn(account, password) },
                    ),
                )
            }

            Spacer(Modifier.height(12.dp))
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween,
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    modifier = Modifier.clickable { onRememberChange(!state.rememberCredentials) },
                ) {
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
                    Spacer(Modifier.width(8.dp))
                    Text("保持登录状态", color = muted, style = MaterialTheme.typography.bodySmall)
                }
                Text(
                    "忘记密码？",
                    color = c.primary,
                    style = MaterialTheme.typography.bodySmall,
                    modifier = Modifier
                        .clip(RoundedCornerShape(6.dp))
                        .clickable { showForgot = true }
                        .padding(horizontal = 4.dp, vertical = 6.dp),
                )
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
                    Text("登录校园平台", style = MaterialTheme.typography.labelLarge, color = Color.White)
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
                        Text(message, style = MaterialTheme.typography.bodySmall, color = ink)
                    }
                }
            }

            Spacer(Modifier.height(48.dp))
            Text(
                text = "贺州学院信息化办公室 · 统一身份认证",
                color = muted,
                style = MaterialTheme.typography.labelMedium,
                textAlign = TextAlign.Center,
                modifier = Modifier.fillMaxWidth(),
            )
            Spacer(Modifier.height(6.dp))
            Text(
                text = "问题反馈 QQ：3410310034",
                color = muted,
                style = MaterialTheme.typography.labelMedium,
                textAlign = TextAlign.Center,
                modifier = Modifier.fillMaxWidth(),
            )
            Spacer(Modifier.height(12.dp))
        }
    }

    if (showForgot) {
        AlertDialog(
            onDismissRequest = { showForgot = false },
            containerColor = c.surfaceLowest,
            title = {
                Text("密码找回说明", style = MaterialTheme.typography.headlineMedium, color = ink)
            },
            text = {
                Text(
                    "请联系学校信息中心或使用校园门户绑定手机号重置统一认证密码。",
                    style = MaterialTheme.typography.bodyMedium,
                    color = muted,
                )
            },
            confirmButton = {
                TextButton(onClick = { showForgot = false }) {
                    Text("知道了", color = c.primary, fontWeight = FontWeight.SemiBold)
                }
            },
        )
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
        focusedTextColor = c.ink,
        unfocusedTextColor = c.ink,
    )
}
