Namespace App

    ''' <summary>
    ''' ２つのコントロールの定義
    ''' </summary>
    ''' <remarks></remarks>
    Public Class PairControl

        Private _PairTextBox As TextBox
        Private _PairComboBox As ComboBox

        Public Property PairTextBox() As TextBox
            Get
                Return _PairTextBox
            End Get
            Set(ByVal value As TextBox)
                _PairTextBox = value
            End Set
        End Property

        Public Property PairComboBox() As ComboBox
            Get
                Return _PairComboBox
            End Get
            Set(ByVal value As ComboBox)
                _PairComboBox = value
            End Set
        End Property

    End Class

    ''' <summary>
    ''' イベントハンドラーを扱うクラス
    ''' </summary>
    ''' <remarks></remarks>
    Public Class EventClass

        Private _Form As Form
        Property Form() As Form
            Get
                Return _Form
            End Get
            Set(ByVal value As Form)
                _Form = value
            End Set
        End Property

        Public Sub New(ByVal f As Form)
            _Form = f
        End Sub

#Region "金額TextBox"

        ''' <summary>
        ''' 桁区切り数値にする。
        ''' 入力無いならゼロ。
        ''' </summary>
        Public Sub 金額TextBox_Validating(ByVal sender As System.Object, ByVal e As System.ComponentModel.CancelEventArgs)

            Try
                If Util.ControlUtil.IsSameType(sender.GetType, GetType(TextBox)) Then

                    Dim _textBox As TextBox = DirectCast(sender, TextBox)

                    Dim lngNew As Long
                    Dim strNew As String

                    Long.TryParse(_textBox.Text.Replace(",", ""), lngNew)
                    strNew = String.Format("{0:#,##0}", lngNew)
                    _textBox.Text = strNew

                End If

            Catch ex As Exception
                Throw New Exception("金額TextBox_Validatingでエラーが発生しました。", ex)
            End Try

        End Sub

        ''' <summary>
        ''' 桁区切り数値にする。
        ''' 入力無いならそのままで、ゼロならゼロのまま。
        ''' </summary>
        Public Sub 金額TextBox_EmptyOK_Validating(ByVal sender As System.Object, ByVal e As System.ComponentModel.CancelEventArgs)

            Try
                If Util.ControlUtil.IsSameType(sender.GetType, GetType(TextBox)) Then

                    Dim _textBox As TextBox = DirectCast(sender, TextBox)

                    If Not _textBox.Text.Equals("") Then
                        Dim lngNew As Long
                        Dim strNew As String

                        Long.TryParse(_textBox.Text.Replace(",", ""), lngNew)
                        strNew = String.Format("{0:#,##0}", lngNew)
                        _textBox.Text = strNew
                    End If

                End If

            Catch ex As Exception
                Throw New Exception("金額TextBox_EmptyOK_Validatingでエラーが発生しました。", ex)
            End Try

        End Sub

        ''' <summary>
        ''' 桁区切り数値にする。
        ''' 入力はゼロより大きい数字を必須とする。
        ''' </summary>
        Public Sub 金額TextBox_ZeroNG_Validating(ByVal sender As System.Object, ByVal e As System.ComponentModel.CancelEventArgs)

            Try
                Dim _textBox As TextBox = DirectCast(sender, TextBox)
                _textBox.BackColor = System.Drawing.SystemColors.Window

                If (_Form.ActiveControl Is Nothing) OrElse (_Form.ActiveControl.CausesValidation = False) Then
                    Exit Sub
                End If

                If Util.ControlUtil.IsSameType(sender.GetType, GetType(TextBox)) Then

                    Dim lngNew As Long
                    Dim strNew As String

                    Long.TryParse(_textBox.Text.Replace(",", ""), lngNew)

                    '数字の場合だけチェック
                    If KLib.Util.StringInformation.IsNumeric(lngNew) Then
                        If lngNew <= 0 Then
                            _Form.ActiveControl = _textBox
                            _textBox.BackColor = Color.Yellow
                        Else
                            strNew = String.Format("{0:#,##0}", lngNew)
                            _textBox.Text = strNew
                        End If

                    End If

                End If

            Catch ex As Exception
                Throw New Exception("金額TextBox_ZeroNG_Validatingでエラーが発生しました。", ex)
            End Try

        End Sub

        ''' <summary>
        ''' 桁区切りを取り除く
        ''' </summary>
        Public Sub 金額TextBox_Enter(ByVal sender As System.Object, ByVal e As System.EventArgs)

            Try
                If Util.ControlUtil.IsSameType(sender.GetType, GetType(TextBox)) Then

                    Dim textBox As TextBox = DirectCast(sender, TextBox)

                    If textBox.Text.Equals("") Then
                        Exit Sub
                    End If

                    textBox.Text = textBox.Text.Replace(",", "")

                End If

            Catch ex As Exception
                Throw New Exception("金額TextBox_Enterでエラーが発生しました。", ex)
            End Try

        End Sub

#End Region

#Region "ゼロTextBox"

        ''' <summary>
        ''' 入力ない場合は"0"
        ''' </summary>
        Public Sub ゼロTextBox_Validating(ByVal sender As System.Object, ByVal e As System.ComponentModel.CancelEventArgs)

            Try
                If Util.ControlUtil.IsSameType(sender.GetType, GetType(TextBox)) Then

                    Dim _textBox As TextBox = DirectCast(sender, TextBox)

                    If _textBox.Text.Equals("") Then
                        _textBox.Text = "0"
                    End If

                End If

            Catch ex As Exception
                Throw New Exception("ゼロTextBox_Validatingでエラーが発生しました。", ex)
            End Try

        End Sub

#End Region

#Region "TextBoxとComboBoxをペアで処理する"

        Private _PairControl As List(Of PairControl)
        Property PairControl() As List(Of PairControl)
            Get
                Return _PairControl
            End Get
            Set(ByVal value As List(Of PairControl))
                _PairControl = value
            End Set
        End Property

        ''' <summary>
        ''' ペアで処理するコントロールをセットする
        ''' </summary>
        ''' <param name="textBox"></param>
        ''' <param name="comboBox"></param>
        ''' <remarks></remarks>
        Public Sub SetPairControl(ByVal textBox As TextBox, ByVal comboBox As ComboBox)

            If _PairControl Is Nothing Then
                _PairControl = New List(Of PairControl)
            End If

            Dim p As New PairControl
            p.PairTextBox = textBox
            p.PairComboBox = comboBox
            _PairControl.Add(p)

        End Sub

        ''' <summary>
        ''' テキストボックスのテキスト変更時、コンボボックスの選択も変更する
        ''' </summary>
        Public Sub PairTextBox_Validating(ByVal sender As System.Object, ByVal e As System.ComponentModel.CancelEventArgs)

            Try
                If _PairControl Is Nothing Then
                    Exit Sub
                End If

                If (_Form.ActiveControl Is Nothing) OrElse (_Form.ActiveControl.CausesValidation = False) Then
                    Exit Sub
                End If

                If Util.ControlUtil.IsSameType(sender.GetType, GetType(TextBox)) Then

                    Dim textBox As TextBox = DirectCast(sender, TextBox)

                    For i As Integer = 0 To _PairControl.Count - 1
                        If textBox Is _PairControl(i).PairTextBox Then

                            'コンボボックスで選ぶ場合はチェックしない
                            If (_Form.ActiveControl Is _PairControl(i).PairComboBox) Then
                                Exit Sub
                            End If

                            'テキストボックスの値に合わせてコンボボックスの選択も変更する
                            入力チェックPairTextBox(textBox, _PairControl(i).PairComboBox)

                        End If
                    Next

                End If

            Catch ex As Exception
                Throw New Exception("PairTextBox_Validatingでエラーが発生しました。", ex)
            End Try

        End Sub

        ''' <summary>
        ''' コンボボックスの選択変更時、テキストボックスのテキストも変更する
        ''' </summary>
        Public Sub PairComboBox_SelectedIndexChanged(ByVal sender As System.Object, ByVal e As System.EventArgs)

            Try
                If _PairControl Is Nothing Then
                    Exit Sub
                End If

                If (_Form.ActiveControl Is Nothing) OrElse (_Form.ActiveControl.CausesValidation = False) Then
                    Exit Sub
                End If

                If Util.ControlUtil.IsSameType(sender.GetType, GetType(ComboBox)) Then

                    Dim comboBox As ComboBox = DirectCast(sender, ComboBox)

                    'セットされてなければ終了
                    If Not App.Control.ComboClass.GetHasSetted(comboBox) Then
                        Exit Sub
                    End If

                    For i As Integer = 0 To _PairControl.Count - 1
                        'ペアをみつける
                        If comboBox Is _PairControl(i).PairComboBox Then
                            'コンボボックスの選択に合わせてテキストボックスの値も変更する
                            If Not 入力チェックPairComboBox(_PairControl(i).PairTextBox, comboBox) Then
                                Exit Sub
                            End If

                        End If
                    Next

                End If

            Catch ex As Exception
                Throw New Exception("PairComboBox_SelectedIndexChangedでエラーが発生しました。", ex)
            End Try

        End Sub

        Public Function 入力チェックPairTextBox( _
              ByVal pairTextBox As TextBox _
            , ByVal pairComboBox As ComboBox _
            ) As Boolean

            Try
                pairTextBox.BackColor = Color.White

                If pairTextBox.Text.Equals("") Then

                    If IsOption(pairComboBox) Then
                        pairComboBox.SelectedIndex = 0
                    Else
                        pairTextBox.Text = App.Control.ComboClass.GetValueByIndex(pairComboBox, pairComboBox.SelectedIndex)
                    End If

                    Return True

                End If

                'コンボボックスも変更
                Dim index As Integer = App.Control.ComboClass.GetIndexByValue(pairComboBox, pairTextBox.Text)
                If index >= 0 Then
                    pairComboBox.SelectedIndex = index
                Else
                    MessageBox.Show("指定値はありません。")
                    _Form.ActiveControl = pairTextBox
                    Return False
                End If

                Return True

            Catch ex As Exception
                Throw New Exception("pairTextBoxのチェック処理", ex)
            End Try

        End Function

        Public Shared Function 入力チェックPairComboBox( _
              ByVal pairTextBox As TextBox _
            , ByVal pairComboBox As ComboBox _
            ) As Boolean

            Try
                pairTextBox.BackColor = Color.White

                If (pairComboBox.SelectedIndex = 0) And IsOption(pairComboBox) Then
                    '選択なし、全てなどの場合
                    pairTextBox.Text = ""
                Else
                    pairTextBox.Text = App.Control.ComboClass.GetValueByIndex(pairComboBox, pairComboBox.SelectedIndex)
                End If

                Return True

            Catch ex As Exception
                Throw New Exception("PairComboBoxのチェック処理", ex)
            End Try

        End Function

        Private Shared Function IsOption( _
              ByVal pairComboBox As ComboBox _
            ) As Boolean

            Dim strVal As String = App.Control.ComboClass.GetValueByIndex(pairComboBox, 0)

            If Not Integer.TryParse(strVal, 0) Then
                '選択なし、全てなどの場合
                Return True
            Else
                Return False
            End If

        End Function

#End Region

    End Class

End Namespace
