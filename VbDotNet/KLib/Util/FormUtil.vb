Namespace Util

    Public Class FormUtil

        ''' <summary>
        ''' Enterキー押下で次のコントロールに移動する。
        ''' Shift + Enter だと後方へ移動する。
        ''' ラジオボタンはひとつだけTabStopをtrueに設定しておく。
        ''' </summary>
        ''' <param name="f">フォーム</param>
        ''' <param name="e"></param>
        Public Shared Function Form_KeyDown( _
          ByVal f As Form _
        , ByVal e As System.Windows.Forms.KeyEventArgs _
        ) As Boolean

            Try
                Dim nowActiveControl As Control

                If f.ActiveControl.GetType Is GetType(SplitContainer) Then
                    'SplitContainerを使用している場合、SplitContainer上のコントロールにフォーカスがあると、
                    'アクティブコントロールが常にSplitContainerになってしまう。（仕様？）
                    'よって以下の対処する。
                    Dim splitActiveCtr As SplitContainer = DirectCast(f.ActiveControl, SplitContainer)
                    nowActiveControl = splitActiveCtr.ActiveControl

                Else
                    nowActiveControl = f.ActiveControl
                End If

                '■テキストボックス
                '■コンボボックス
                '■ラジオボタン
                If _
                        Util.ControlUtil.IsSameType(nowActiveControl.GetType, GetType(TextBox)) _
                OrElse Util.ControlUtil.IsSameType(nowActiveControl.GetType, GetType(ComboBox)) _
                OrElse Util.ControlUtil.IsSameType(nowActiveControl.GetType, GetType(RadioButton)) _
                Then
                    Select Case e.KeyCode
                        Case Keys.Enter
                            Dim forward As Boolean = e.Modifiers <> Keys.Shift
                            f.SelectNextControl(nowActiveControl, forward, True, True, True)
                            'e.Handled = True
                            e.SuppressKeyPress = True '：.NET Framework 2.0以降はこれでビープ音が鳴らない
                            Return True
                    End Select

                End If

                '■チェックボックス
                'Enterキーでチェックを変更する（移動はしない）
                '移動は右矢印キーで可能
                If _
                       Util.ControlUtil.IsSameType(nowActiveControl.GetType, GetType(CheckBox)) _
                Then
                    Select Case e.KeyCode
                        Case Keys.Enter
                            Dim chk As CheckBox = DirectCast(nowActiveControl, CheckBox)
                            chk.Checked = Not chk.Checked
                            'e.Handled = True
                            e.SuppressKeyPress = True '：.NET Framework 2.0以降はこれでビープ音が鳴らない
                            Return True
                    End Select
                End If

                Return False

            Catch ex As Exception
                Throw New Exception("フォームキーダウンイベント処理でエラーが発生しました。", ex)
            End Try

        End Function

    End Class

End Namespace
