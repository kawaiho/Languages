Public Class BindTestForm

    Private ReadOnly _viewModel As New BindTestFormViewModel

    Public Sub New()
        Me._viewModel = New BindTestFormViewModel()
        InitializeComponent()
    End Sub

    Private Sub Form1_Load(sender As System.Object, e As System.EventArgs) Handles MyBase.Load
        ' コントロールにviewModelのプロパティをデータバインディングする
        Me.connectIDTextBox.DataBindings.Add("Text", Me._viewModel, "ConnectID", False, DataSourceUpdateMode.OnPropertyChanged)
    End Sub


    Private Sub connectIDTextBox_Validating(sender As System.Object, e As System.ComponentModel.CancelEventArgs) Handles connectIDTextBox.Validating

        Debug.WriteLine("connectIDTextBox_Validating")

        If Me.connectIDTextBox.Text.Length > 0 Then
            Dim msg As Messager = _viewModel.connectIDTextBox_Validating
            If msg.Status = Messager.MessagerStatus.Ng Then
                Me.messageLabel.Text = msg.Message
                e.Cancel = True
            End If
        End If

    End Sub
    Private Sub connectIDTextBox_Validated(sender As System.Object, e As System.EventArgs) Handles connectIDTextBox.Validated
        Debug.WriteLine("connectIDTextBox_Validated")
        _viewModel.connectIDTextBox_Validated()
    End Sub

    Private Sub checkButton_Click(sender As System.Object, e As System.EventArgs) Handles checkButton.Click
        showMessage(Me.connectIDTextBox.Text + ", " + _viewModel.ConnectID)
    End Sub

    Private Sub clearButton_Click(sender As System.Object, e As System.EventArgs) Handles clearButton.Click
        Me.connectIDTextBox.Text = String.Empty
        Me.messageLabel.Text = String.Empty
    End Sub

    Private Sub showMessage(ByVal obj As Object)
        Debug.WriteLine(":" + obj.ToString)
    End Sub

    Private Sub Form1_FormClosing(sender As System.Object, e As System.Windows.Forms.FormClosingEventArgs) Handles MyBase.FormClosing
        Debug.WriteLine(ActiveControl.Name)
    End Sub

    Private Sub BindTestForm_LocationChanged(sender As System.Object, e As System.EventArgs) Handles MyBase.LocationChanged

    End Sub
End Class
