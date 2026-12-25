// Escolhe a integração HTML apenas no Flutter Web compilado em JavaScript.
// Nas demais plataformas, a tela mantém a opção de abrir o pagamento.
export 'pix_payment_frame_stub.dart'
    if (dart.library.html) 'pix_payment_frame_web.dart';
