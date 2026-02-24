Namespace Util

    ''' <summary>
    ''' コントロールの処理
    ''' </summary>
    ''' <remarks>
    ''' コンテナの複数のコントロールに対して、一括で行いたい場合に利用する
    ''' </remarks>
    Public Class ControlUtil

#Region "Enable"

        ''' <summary>
        ''' コンテナに含まれるに複数のコントロールを使用可不可を変更する。
        ''' ラベルは処理しない。
        ''' </summary>
        ''' <param name="controls">コンテナ</param>
        ''' <param name="enabled">不可にするならfalse</param>
        Public Shared Sub SetEnable(ByVal controls As System.Windows.Forms.Control, ByVal enabled As Boolean)

            For Each ctr As System.Windows.Forms.Control In controls.Controls

                Select Case True
                    Case ctr.GetType Is GetType(Label) OrElse (ctr.GetType.BaseType Is GetType(Label))
                        'ラベルは処理しない

                    Case Else
                        'その他
                        ctr.Enabled = enabled

                End Select

            Next

        End Sub

#End Region

#Region "BackColor"

        ''' <summary>
        ''' コンテナに含まれるにテキストボックスの背景色を変更する。
        ''' </summary>
        ''' <param name="controls">一括処理の対象となるコンテナ</param>
        ''' <param name="color">色の指定</param>
        ''' <param name="keyword">（任意）
        ''' 処理対象になるテキストボックスの名称に含まれる共通のキーワード。
        ''' 指定無しの場合は全てのテキストボックスが対象となる。
        ''' </param>
        Public Shared Sub ChangeBackColorForTextBox(ByVal controls As System.Windows.Forms.Control, ByVal color As System.Drawing.Color, Optional ByVal keyword As String = "")

            Try
                For Each ctr As System.Windows.Forms.Control In controls.Controls

                    If ControlUtil.IsSameType(ctr.GetType, GetType(TextBox)) Then

                        If keyword.Equals("") Then
                            ctr.BackColor = color
                        Else
                            If (ctr.Name.IndexOf(keyword) >= 0) Then
                                ctr.BackColor = color
                            End If
                        End If

                    Else
                        If IsContainer(ctr) Then
                            If ctr.Controls.Count > 0 Then
                                '再帰呼び出し
                                ChangeBackColorForTextBox(ctr, color, keyword)
                            Else
                            End If
                        Else
                        End If

                    End If

                Next

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

#End Region

#Region "値のクリア"

        ''' <summary>
        ''' コンテナに含まれるにコントロールの値をクリアする。(ラベルを除く)
        ''' </summary>
        ''' <param name="controls">一括処理の対象となるコンテナ</param>
        ''' <param name="changesBackColor">（デフォルトはTrue）テキストボックスのバックカラーを白にするかどうか。</param>
        ''' <remarks>
        ''' TextBox.Text = ""
        ''' CheckBox.Checked = false
        ''' ComboBox.SelectedIndex = 0
        ''' </remarks>
        Public Shared Sub ClearForAllControls(ByVal controls As System.Windows.Forms.Control, Optional ByVal changesBackColor As Boolean = True)

            Try
                For Each ctr As System.Windows.Forms.Control In controls.Controls

                    If ControlUtil.IsSameType(ctr.GetType, GetType(TextBox)) Then

                        ctr.Text = ""

                        If changesBackColor Then
                            ctr.BackColor = Color.White
                        End If

                    ElseIf ControlUtil.IsSameType(ctr.GetType, GetType(CheckBox)) Then

                        DirectCast(ctr, CheckBox).Checked = False

                    ElseIf ControlUtil.IsSameType(ctr.GetType, GetType(ComboBox)) Then

                        'データソースが無いとエラーが発生する
                        If App.Control.ComboClass.GetHasSetted(DirectCast(ctr, ComboBox)) Then

                            'Enable = false の場合、エラーが発生する?
                            Try
                                'If ctr.Enabled Then
                                '    DirectCast(ctr, ComboBox).SelectedIndex = 0
                                'End If
                                DirectCast(ctr, ComboBox).SelectedIndex = 0
                            Catch ex As Exception
                                Console.WriteLine(ex.Message)
                            End Try

                        End If

                    Else
                        If IsContainer(ctr) Then
                            If ctr.Controls.Count > 0 Then
                                '再帰呼び出し
                                ClearForAllControls(ctr, changesBackColor)

                            Else
                            End If
                        Else
                        End If

                    End If

                Next

            Catch ex As Exception
                Throw ex
            End Try

        End Sub


        ''' <summary>
        ''' コンテナに含まれるにテキストボックスの値をクリアする。
        ''' </summary>
        ''' <param name="controls">一括処理の対象となるコンテナ</param>
        ''' <param name="keyword">（指定）
        ''' 処理対象になるテキストボックスの名称に含まれる共通のキーワード。
        ''' 指定無しの場合は全てのテキストボックスが対象となる。
        ''' </param>
        ''' <param name="changesBackColor">（デフォルトはTrue）テキストボックスのバックカラーを白にするかどうか。</param>
        Public Shared Sub ClearForTextBox(ByVal controls As System.Windows.Forms.Control, Optional ByVal keyword As String = "", Optional ByVal changesBackColor As Boolean = True)

            Try
                For Each ctr As System.Windows.Forms.Control In controls.Controls

                    If IsSameType(ctr.GetType, GetType(TextBox)) Then

                        If keyword.Equals("") Then
                            ctr.Text = ""
                        Else
                            If (ctr.Name.IndexOf(keyword) >= 0) Then
                                ctr.Text = ""
                            End If
                        End If

                        If changesBackColor Then
                            ctr.BackColor = Color.White
                        End If

                    Else
                        If IsContainer(ctr) Then
                            If ctr.Controls.Count > 0 Then
                                '再帰呼び出し
                                ClearForTextBox(ctr, keyword, changesBackColor)
                            Else
                            End If
                        Else
                        End If

                    End If

                Next

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

        ''' <summary>
        ''' コンテナに含まれるにラベルの値をクリアする。
        ''' </summary>
        ''' <param name="controls">一括処理の対象となるコンテナ</param>
        ''' <param name="keyword">（任意）
        ''' 処理対象になるラベルの名称に含まれる共通のキーワード。
        ''' 指定無しの場合は全てのラベルが対象となる。
        ''' </param>
        Public Shared Sub ClearForLabel(ByVal controls As System.Windows.Forms.Control, Optional ByVal keyword As String = "")

            Try
                For Each ctr As System.Windows.Forms.Control In controls.Controls

                    If IsSameType(ctr.GetType, GetType(Label)) Then
                        If keyword.Equals("") Then
                            ctr.Text = ""
                        Else
                            If (ctr.Name.IndexOf(keyword) >= 0) Then
                                ctr.Text = ""
                            End If
                        End If
                    Else
                        If IsContainer(ctr) Then
                            If ctr.Controls.Count > 0 Then
                                '再帰呼び出し
                                ClearForLabel(ctr, keyword)
                            Else
                            End If
                        Else
                        End If

                    End If

                Next

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

        ''' <summary>
        ''' コンテナに含まれるにチェックボックスのチェックを一括処理する。
        ''' </summary>
        ''' <param name="controls">一括処理の対象となるコンテナ</param>
        ''' <param name="keyword">（任意）
        ''' 処理対象になるチェックボックスの名称に含まれる共通のキーワード。
        ''' 指定無しの場合は全てのチェックボックスが対象となる。
        ''' </param>
        ''' <param name="checked">（デフォルトはFalse）チェックするかどうか。</param>
        Public Shared Sub ClearForCheckBox(ByVal controls As System.Windows.Forms.Control, Optional ByVal keyword As String = "", Optional ByVal checked As Boolean = False)

            Try
                Dim chkControl As CheckBox

                For Each ctr As System.Windows.Forms.Control In controls.Controls

                    If IsSameType(ctr.GetType, GetType(CheckBox)) Then

                        chkControl = DirectCast(ctr, CheckBox)

                        If keyword.Equals("") Then
                            chkControl.Checked = checked
                        Else
                            If (ctr.Name.IndexOf(keyword) >= 0) Then
                                chkControl.Checked = checked
                            End If
                        End If

                    Else
                        If IsContainer(ctr) Then
                            If ctr.Controls.Count > 0 Then
                                '再帰呼び出し
                                ClearForCheckBox(ctr, keyword, checked)
                            Else
                            End If
                        Else
                        End If

                    End If

                Next

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

        ''' <summary>
        ''' コンテナに含まれるにコンボボックスの選択されたインデックスを一括処理する。
        ''' </summary>
        ''' <param name="controls">一括処理の対象となるコンテナ</param>
        ''' <param name="keyword">（任意）
        ''' 処理対象になるコンボボックスの名称に含まれる共通のキーワード。
        ''' 指定無しの場合は全てのコンボボックスが対象となる。
        ''' </param>
        ''' <param name="index">（デフォルトは0）選択されたインデックス。</param>
        Public Shared Sub ClearForComboBox(ByVal controls As System.Windows.Forms.Control, Optional ByVal keyword As String = "", Optional ByVal index As Integer = 0)

            Try
                Dim comboBox As ComboBox

                For Each ctr As System.Windows.Forms.Control In controls.Controls

                    If IsSameType(ctr.GetType, GetType(ComboBox)) Then

                        comboBox = DirectCast(ctr, ComboBox)

                        If comboBox.Enabled Then

                            If keyword.Equals("") OrElse (comboBox.Name.IndexOf(keyword) >= 0) Then
                                'データソースが無いとエラーが発生する
                                If App.Control.ComboClass.GetHasSetted(comboBox) Then
                                    'Enable = false の場合、エラーが発生する
                                    If comboBox.Enabled Then
                                        comboBox.SelectedIndex = index
                                    End If

                                End If

                            End If

                        End If

                    Else
                        If IsContainer(ctr) Then
                            If ctr.Controls.Count > 0 Then
                                '再帰呼び出し
                                ClearForComboBox(ctr, keyword, index)
                            Else
                            End If
                        Else
                        End If

                    End If

                Next

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

#End Region

#Region "調べる"

        ''' <summary>
        ''' コンテナならTrue。（GroupBox,Panel,TableLayoutPanel,FlowLayoutPanel,SplitContainer,TabPage,TabControl）
        ''' </summary>
        ''' <param name="ctr">調べる対象のコントロール</param>
        Public Shared Function IsContainer(ByVal ctr As System.Windows.Forms.Control) As Boolean

            Try
                Select Case True
                    Case _
                      ctr.GetType Is GetType(GroupBox) _
                    , ctr.GetType Is GetType(Panel) _
                    , ctr.GetType Is GetType(TableLayoutPanel) _
                    , ctr.GetType Is GetType(FlowLayoutPanel) _
                    , ctr.GetType Is GetType(SplitContainer) _
                    , ctr.GetType Is GetType(TabPage) _
                    , ctr.GetType Is GetType(TabControl)

                        Return True

                    Case Else
                        Return False

                End Select

            Catch ex As Exception
                Throw ex
            End Try

        End Function

        ''' <summary>
        ''' タイプが同じかどうかを調べる
        ''' </summary>
        ''' <param name="targetType">調査対象のタイプ（MyTextBoxなどの継承して作成されたタイプ）</param>
        ''' <param name="compareType">比較対象のタイプ（TextBoxなどの原型のタイプ）</param>
        Public Shared Function IsSameType(ByVal targetType As Type, ByVal compareType As Type) As Boolean

            Try
                If targetType Is compareType Then
                    Return True
                ElseIf targetType.BaseType Is GetType(System.Windows.Forms.Control) Then
                    Return False
                Else
                    Return IsSameType(targetType.BaseType, compareType)
                End If

            Catch ex As Exception
                Throw ex
            End Try

        End Function

#End Region

#Region "コントロールの取得"

        ''' <summary>
        ''' コンテナに含まれるにコントロールを取得する。
        ''' </summary>
        ''' <param name="container">複数のコントロールを含むコンテナ</param>
        ''' <param name="targetControlName">指定コントロールの名称</param>
        Public Shared Function GetChildControl( _
          ByVal container As System.Windows.Forms.Control _
        , ByVal targetControlName As String _
        ) As System.Windows.Forms.Control

            Try
                Dim ctrKo As System.Windows.Forms.Control
                Dim sp As String = " "
                Dim ctr As System.Windows.Forms.Control

                For Each ctrKo In container.Controls

                    If ctrKo.Name.Equals(targetControlName) Then
                        Return ctrKo
                    Else
                        If ctrKo.Controls.Count > 0 Then
                            ctr = GetChildControl(ctrKo, targetControlName)
                            If ctr IsNot Nothing Then
                                Return ctr
                            End If
                        End If

                    End If

                Next

                Return Nothing

            Catch ex As Exception
                Throw ex
            End Try

        End Function

        ''' <summary>
        ''' コンテナに含まれるにコントロールを取得する。
        ''' GetChildControlと同じ機能。やり方が違うだけで、結果は同じ。
        ''' </summary>
        ''' <param name="container">複数のコントロールを含むコンテナ</param>
        ''' <param name="targetControlName">指定コントロールの名称</param>
        Public Shared Function GetChildControl2( _
          ByVal container As System.Windows.Forms.Control _
        , ByVal targetControlName As String _
        ) As System.Windows.Forms.Control

            Try
                Dim myPropertyInfo As System.Reflection.PropertyInfo

                myPropertyInfo = container.GetType().GetProperty(targetControlName _
                                    , System.Reflection.BindingFlags.Instance _
                                    Or System.Reflection.BindingFlags.NonPublic)

                If myPropertyInfo IsNot Nothing Then
                    Return DirectCast(myPropertyInfo.GetValue(container, Nothing), System.Windows.Forms.Control)
                End If

                Return Nothing

            Catch ex As Exception
                Throw ex
            End Try

        End Function

        Private Shared getAllControlsResult As New List(Of Control)

        ''' <summary>
        ''' フォームやコンテナに含まれる指定のコントロールタイプのコントロールを全て返します
        ''' </summary>
        ''' <param name="container">コンテナ</param>
        ''' <param name="controlType">コントロールタイプ</param>
        ''' <returns>コントロールのコレクション</returns>
        ''' <remarks>指定のタイプが無ければnothingを返します</remarks>
        Public Shared Function GetAllControls( _
          ByVal container As Control _
        , ByVal controlType As Type _
        ) As List(Of Control)

            Dim childCtl As Control
            Dim ctls As New List(Of Control)

            For Each childCtl In container.Controls

                If childCtl.GetType.Name.Equals(controlType) Then
                    SetControl(childCtl, getAllControlsResult, controlType)
                Else
                    If childCtl.Controls.Count > 0 Then
                        ctls = GetAllControls(childCtl, controlType)
                    Else
                        SetControl(childCtl, getAllControlsResult, controlType)
                    End If

                End If
            Next

            If getAllControlsResult.Count > 0 Then
                Return getAllControlsResult
            Else
                Return Nothing
            End If

        End Function

        ''' <summary>
        ''' コントロールが指定のコントロールタイプと一致すれば追加します
        ''' </summary>
        ''' <param name="ctl">追加対象のコントロール</param>
        ''' <param name="ctls">追加されるコントールコレクション</param>
        ''' <param name="controlType">コントロールのタイプ</param>
        ''' <remarks></remarks>
        Private Shared Sub SetControl(ByVal ctl As Control, ByRef ctls As List(Of Control), ByVal controlType As Type)
            If ctl.GetType Is controlType Then
                ctls.Add(ctl)
            End If
        End Sub

#End Region

    End Class

End Namespace
