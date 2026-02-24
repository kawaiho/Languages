Namespace InputCheck

    ''' <summary>
    ''' エラープロバイダーを使用した入力チェッククラス
    ''' </summary>
    ''' <remarks>
    ''' 必須チェック、桁数チェックが可能。
    ''' </remarks>
    Public Class CustomErrorProvider

#Region "変数"

        Private _errorProvider As ErrorProvider

#End Region

#Region "コンストラクタ"

        Public Sub New(ByVal errorProvider As ErrorProvider)
            _errorProvider = errorProvider
        End Sub

#End Region

        ''' <summary>
        ''' 指定したLengthかどうかをチェックする
        ''' </summary>
        ''' <param name="control">コントロール</param>
        ''' <param name="length">Length</param>
        Public Sub CheckLength(ByVal control As System.Windows.Forms.Control, ByVal length As Integer)

            Select Case True
                Case control.GetType Is GetType(TextBox)
                    If DirectCast(control, TextBox).Text.Length = length Then
                        _errorProvider.SetError(control, "")
                    Else
                        _errorProvider.SetError(control, length & "桁で入力して下さい。")
                    End If

                Case Else

            End Select

        End Sub

        ''' <summary>
        ''' 入力済みかどうかをチェックする
        ''' </summary>
        ''' <param name="control">コントロール</param>
        ''' <param name="errorIconAlignment">アイコンの位置</param>
        Public Sub CheckHissu( _
          ByVal control As System.Windows.Forms.Control _
        , Optional ByVal errorIconAlignment As ErrorIconAlignment = ErrorIconAlignment.MiddleRight _
        )

            If Util.ControlUtil.IsSameType(control.GetType, GetType(TextBox)) Then
                Dim textBox As TextBox = DirectCast(control, TextBox)

                If textBox.Text.Length > 0 Then
                    _errorProvider.SetError(control, "")
                Else
                    _errorProvider.SetIconAlignment(control, errorIconAlignment)
                    _errorProvider.SetError(control, "必須入力です。")
                End If

            ElseIf Util.ControlUtil.IsSameType(control.GetType, GetType(CheckBox)) Then
                Dim checkBox As CheckBox = DirectCast(control, CheckBox)

                If checkBox.Checked Then
                    _errorProvider.SetError(control, "")
                Else
                    _errorProvider.SetIconAlignment(control, errorIconAlignment)
                    _errorProvider.SetError(control, "チェックは必須です。")
                End If

            ElseIf Util.ControlUtil.IsSameType(control.GetType, GetType(ComboBox)) Then
                Dim comboBox As ComboBox = DirectCast(control, ComboBox)

                If comboBox.Text.Length > 0 Then
                    _errorProvider.SetError(control, "")
                Else
                    _errorProvider.SetIconAlignment(control, errorIconAlignment)
                    _errorProvider.SetError(control, "何か入力するか選択して下さい。")
                End If

            End If

        End Sub

        ''' <summary>
        ''' エラーのコントロールが存在するかどうか
        ''' </summary>
        ''' <returns>エラーのコントロールがあればTrue</returns>
        Public Function IsExistError() As Boolean

            For Each ctr As System.Windows.Forms.Control In _errorProvider.ContainerControl.Controls

                If Not _errorProvider.GetError(ctr).Equals("") Then
                    Return True
                End If

            Next

            Return False

        End Function

        ''' <summary>
        ''' エラーの最初のコントロールを返す
        ''' </summary>
        ''' <returns>なければnohing</returns>
        Public Function GetFirstErrorControl() As System.Windows.Forms.Control

            Dim rtnControl As System.Windows.Forms.Control = Nothing

            For Each ctr As System.Windows.Forms.Control In _errorProvider.ContainerControl.Controls

                If Not _errorProvider.GetError(ctr).Equals("") Then
                    rtnControl = ctr
                End If

            Next

            Return rtnControl


        End Function

        ''' <summary>
        ''' デバッグ用。値のコンソール出力。
        ''' </summary>
        ''' <remarks>
        ''' 出力対象は以下。
        ''' １．エラーの最初のコントロール名
        ''' ２．全てのコントロール名とエラーメッセージ
        ''' </remarks>
        Public Sub ShowMessage()

            'エラーの最初のコントロール
            DebugUtil.Dw.ShowMemberInfo(GetFirstErrorControl.Name, "エラーの最初のコントロール")
            Console.WriteLine("")

            'エラーメッセージ
            Dim msg As New StringBuilder
            For Each ctr As System.Windows.Forms.Control In _errorProvider.ContainerControl.Controls
                msg.Append(ctr.Name)
                msg.Append(":")
                msg.Append(_errorProvider.GetError(ctr))
                Console.WriteLine(msg.ToString)
                msg.Length = 0
            Next

        End Sub

    End Class

End Namespace
