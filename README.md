# Brasil City RP — projeto Web + multiplayer experimental

Este pacote é uma continuação do protótipo Godot 4. Ele mantém o mapa regional simplificado (Bauru, Jaú, Marília, Botucatu, Lins e São Carlos), personagem, carro, posto, trânsito NPC, GPS e tarefas simples. Também acrescenta uma primeira camada experimental de multiplayer por WebSocket.

## Estado real do projeto

- Protótipo 3D jogável local: presente no projeto original.
- Controles touch e botões reposicionados para telas menores: implementados no código; precisam ser validados em aparelho.
- Câmera acompanha o jogador ao entrar/sair do carro: implementado.
- Cliente WebSocket e avatares remotos: implementação inicial.
- Servidor WebSocket: implementação inicial em `server/`.
- Exportação Web: preset incluído, mas os arquivos `.wasm`, `.pck` e `index.html` precisam ser gerados pelo editor Godot com os templates de exportação instalados.
- Hospedagem pública: ainda não configurada.

Este é um protótipo, não um jogo comercial final. O multiplayer sincroniza posições básicas; não sincroniza inventário, economia, veículos compartilhados, colisões autoritativas, contas ou persistência. Não use em produção sem testes, validação e proteção adicional do servidor.

## Abrir o projeto

1. Instale o Godot 4.x Standard (não a versão .NET).
2. Abra `project.godot` pelo Project Manager.
3. Instale os templates de exportação correspondentes à versão do editor.
4. Selecione o preset **Web** e exporte para `build/web/index.html`.
5. Publique a pasta `build/web/` em uma hospedagem estática HTTPS que sirva `.wasm` com MIME `application/wasm`.

A exportação Web do Godot 4 usa WebAssembly e WebGL 2.0; selecione o renderizador Compatibility. Veja a documentação oficial: https://docs.godotengine.org/pt-br/4.x/tutorials/export/exporting_for_web.html

## Publicar o servidor multiplayer no Render

O arquivo `render.yaml` contém a configuração inicial do servidor. Depois de colocar este projeto em um repositório Git e conectar esse repositório ao Render, escolha a opção de Blueprint para que ele leia esse arquivo. O serviço terá um endpoint `/health` para verificação e aceitará WebSocket seguro (`wss://`) pelo endereço HTTPS fornecido pelo Render. A publicação do servidor, sozinha, não publica o jogo: o cliente Web ainda precisa ser exportado pelo Godot e hospedado como site estático.

## Servidor multiplayer de teste

Requer Node.js 20 ou superior.

```bash
cd server
npm install
npm start
```

O servidor escuta a porta `9080` por padrão. Para testar na mesma máquina, informe `ws://127.0.0.1:9080` no campo de conexão do jogo. Para jogadores em redes diferentes, o servidor precisa ser publicado em um serviço que aceite conexões WebSocket e TLS; use `wss://` no jogo quando estiver atrás de HTTPS. Não exponha o servidor publicamente sem configurar limites, autenticação, validação de movimento e proteção contra abuso.

## Controles

- WASD ou setas: andar / dirigir.
- E: entrar ou sair do carro quando estiver perto.
- Analógico virtual: movimentar no celular.
- Botões na tela: veículo, abastecer, emprego e missão.
- Selecione uma cidade no GPS para acompanhar a distância aproximada dentro da escala do protótipo.

## Observações técnicas

O ambiente em que este pacote foi preparado não possui o executável/editor Godot, então não foi possível compilar nem executar uma validação do projeto. A sintaxe GDScript e a integração WebSocket ainda precisam ser abertas e testadas no Godot 4.x antes de considerar o build funcional.
