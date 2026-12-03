
<div align="center">

<img src="web/icons/Icon-192.png" width="120" alt="Logo BabyRoutine">

# BabyRoutine

### Organização, cuidado e acompanhamento da rotina infantil

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)
![Version](https://img.shields.io/badge/Versão-1.0.0-B9778F?style=for-the-badge)
![PWA](https://img.shields.io/badge/PWA-Web_App-745362?style=for-the-badge)

**Projeto acadêmico — Sistemas para Internet | UNIESP**

[ Acessar o aplicativo ](https://babyroutine-c7a34.web.app)

</div>

---

## 1. Sobre o projeto

O BabyRoutine é uma aplicação desenvolvida em Flutter e Dart, destinada ao acompanhamento e à organização da rotina de bebês e crianças pequenas.

O projeto surgiu da necessidade de centralizar informações relacionadas aos cuidados infantis, permitindo que pais e responsáveis registrem e consultem atividades diárias de maneira prática, intuitiva e organizada.

A aplicação permite gerenciar múltiplos perfis de bebês, mantendo os registros individuais e facilitando o acompanhamento de suas rotinas.

O BabyRoutine foi disponibilizado como uma Progressive Web App (PWA), permitindo seu acesso pelo navegador e sua instalação na tela inicial de dispositivos compatíveis.

---

## 2. Problema identificado

O acompanhamento da rotina infantil envolve diversas atividades realizadas ao longo do dia, como alimentação, mamadeiras, períodos de sono e trocas de fraldas.

O registro manual dessas informações pode gerar dificuldades, como:

- Esquecimento de horários;
- Perda de informações;
- Dificuldade de acompanhar padrões de sono e alimentação;
- Falta de organização dos registros;
- Dificuldade de acompanhar individualmente a rotina de mais de uma criança.

O BabyRoutine busca solucionar esses problemas por meio de uma ferramenta digital centralizada.

---

## 3. Objetivos

### Objetivo geral

Desenvolver uma aplicação para gerenciamento da rotina infantil, proporcionando uma experiência de uso simples, organizada e acessível.

### Objetivos específicos

- Centralizar os registros das atividades diárias;
- Permitir o gerenciamento de múltiplos perfis;
- Facilitar a consulta ao histórico de atividades;
- Apresentar informações por meio de gráficos e estatísticas;
- Implementar persistência local dos dados;
- Possibilitar a exportação e restauração de backups;
- Disponibilizar a aplicação na Web;
- Aplicar conhecimentos de desenvolvimento de software em uma solução prática.

---

## 4. Funcionalidades

### Gerenciamento de perfis

- Cadastro de múltiplos bebês;
- Registro do nome e da data de nascimento;
- Seleção e alternância entre perfis;
- Edição dos dados cadastrais;
- Exclusão de perfis;
- Personalização com foto;
- Armazenamento individualizado das atividades.

### Mamadeiras

- Registro das mamadeiras;
- Controle de horários;
- Registro de volume;
- Consulta ao histórico;
- Acompanhamento do consumo.

### Sono

- Registro dos períodos de sono;
- Acompanhamento dos horários;
- Controle da duração;
- Consulta aos registros anteriores.

### Alimentação

- Registro das refeições;
- Organização das informações alimentares;
- Acompanhamento dos horários;
- Consulta ao histórico.

### Fraldas

- Registro das trocas de fraldas;
- Acompanhamento das atividades diárias;
- Consulta ao histórico de trocas.

### Histórico de atividades

- Consulta aos registros realizados;
- Organização das informações por bebê;
- Edição de atividades;
- Exclusão de registros.

### Calendário, estatísticas e relatórios

- Visualização das atividades registradas;
- Organização das informações por data;
- Apresentação de gráficos;
- Acompanhamento dos padrões da rotina infantil.

### Backup e restauração

- Exportação de dados em formato JSON;
- Importação de arquivos de backup;
- Possibilidade de restauração das informações.

### Fotos de perfil

- Seleção de imagens do dispositivo;
- Redimensionamento automático;
- Compactação de imagens;
- Conversão para Base64;
- Persistência local da foto;
- Suporte à seleção de imagens maiores que 500 KB, mediante compactação.

---

## 5. Tecnologias utilizadas

| Tecnologia | Finalidade |
|---|---|
| Flutter | Desenvolvimento da interface e da aplicação |
| Dart | Linguagem de programação |
| Material Design | Componentes e organização visual |
| Shared Preferences | Persistência local de dados |
| FL Chart | Construção de gráficos |
| File Picker | Seleção de arquivos e imagens |
| File Saver | Exportação de arquivos |
| Image | Processamento e compactação de imagens |
| JSON | Serialização e armazenamento de informações |
| Base64 | Representação textual das imagens |
| Firebase Hosting | Hospedagem da aplicação Web |
| PWA | Instalação e acesso à aplicação Web |
| Git | Controle de versão |
| GitHub | Hospedagem do código-fonte |
| Visual Studio Code | Ambiente de desenvolvimento |

---

## 6. Dependências do projeto

As dependências estão configuradas no arquivo `pubspec.yaml`.

| Dependência | Restrição de versão |
|---|---|
| Dart SDK | ^3.13.1 |
| cupertino_icons | ^1.0.8 |
| shared_preferences | ^2.5.6 |
| fl_chart | ^1.3.0 |
| file_picker | ^13.1.0 |
| file_saver | ^0.7.0 |
| image | ^4.12.0 |
| flutter_lints | ^6.0.0 |
| flutter_test | Flutter SDK |

As versões efetivamente resolvidas das dependências são registradas no arquivo `pubspec.lock`.

---

## 7. Arquitetura do projeto

A aplicação utiliza uma organização modular, com separação entre telas, serviços e o ponto de entrada principal.

Essa estrutura facilita a manutenção, a reutilização de código e a evolução das funcionalidades.

### Camada de apresentação

Responsável pelas interfaces, formulários, navegação e interação com o usuário.

### Camada de serviços

Responsável pelo gerenciamento dos perfis, armazenamento das atividades e processamento das imagens.

### Camada de persistência

Responsável pelo armazenamento local das informações utilizando Shared Preferences.

### Camada de publicação

Responsável pela disponibilização da aplicação Web por meio do Firebase Hosting.

### Fluxo simplificado

```mermaid
flowchart TD
    A[Usuário] --> B[Interface Flutter]
    B --> C[Gerenciamento de atividades]
    B --> D[Gerenciamento de perfis]
    B --> E[Processamento de imagens]
    C --> F[Shared Preferences]
    D --> F
    E --> F
    F --> G[Armazenamento local]
    F --> H[Exportação de backup JSON]

    style A fill:#F8DCE6,color:#513A46
    style B fill:#B9778F,color:#FFFFFF
    style C fill:#FFF8FA,color:#513A46
    style D fill:#FFF8FA,color:#513A46
    style E fill:#FFF8FA,color:#513A46
    style F fill:#B9778F,color:#FFFFFF
    style G fill:#F8DCE6,color:#513A46
    style H fill:#F8DCE6,color:#513A46
```

---

## 8. Estrutura de diretórios

```text
babyroutine/
│
├── lib/
│   ├── main.dart
│   │
│   ├── screens/
│   │   ├── alimentacao_screen.dart
│   │   ├── backup_screen.dart
│   │   ├── calendario_screen.dart
│   │   ├── editar_atividade_screen.dart
│   │   ├── estatisticas_screen.dart
│   │   ├── fralda_screen.dart
│   │   ├── historico_screen.dart
│   │   ├── mamadeira_screen.dart
│   │   ├── perfil_bebe_screen.dart
│   │   ├── registro_screen.dart
│   │   ├── relatorio_screen.dart
│   │   ├── selecionar_bebe_screen.dart
│   │   └── sono_screen.dart
│   │
│   └── services/
│       ├── bebes_storage.dart
│       └── foto_bebe_storage.dart
│
├── android/
├── ios/
├── linux/
├── macos/
├── windows/
├── web/
│   ├── icons/
│   ├── index.html
│   └── manifest.json
│
├── test/
│   └── widget_test.dart
│
├── .firebaserc
├── .gitignore
├── firebase.json
├── analysis_options.yaml
├── pubspec.yaml
├── pubspec.lock
└── README.md
```

---

## 9. Persistência dos dados

O BabyRoutine utiliza a biblioteca Shared Preferences para armazenar informações localmente.

Os dados são serializados em JSON e organizados por identificadores individuais de cada bebê.

### Principais chaves de armazenamento

| Chave | Finalidade |
|---|---|
| br_perfis_v2 | Lista de perfis cadastrados |
| br_selecionado_v2 | Identificador do bebê selecionado |
| br_migrado_v2 | Controle de migração de dados |
| br_ID_mamadeiras | Registros de mamadeiras |
| br_ID_sonos | Registros de sono |
| br_ID_alimentacoes | Registros de alimentação |
| br_ID_fraldas | Registros de fraldas |
| br_foto_ID | Foto do perfil |

O identificador ID representa o identificador individual de cada bebê.

Essa organização permite manter os registros separados, mesmo quando existem múltiplos perfis cadastrados.

### Limitações da persistência local

Na versão Web, os dados ficam associados ao armazenamento do navegador e à origem da aplicação.

Consequentemente:

- Os dados não são sincronizados automaticamente entre dispositivos;
- A limpeza dos dados do navegador pode remover os registros;
- A utilização de diferentes navegadores pode resultar em armazenamentos independentes;
- O Firebase Hosting hospeda a aplicação, mas não funciona como banco de dados.

Por esse motivo, a exportação periódica de backups é recomendada.

---

## 10. Processamento de imagens

A personalização dos perfis permite selecionar fotos diretamente do dispositivo.

Para reduzir o consumo de armazenamento, foi implementado um mecanismo de processamento utilizando a biblioteca Image.

O processo envolve:

1. Seleção da imagem por meio do File Picker;
2. Leitura dos bytes da imagem;
3. Decodificação;
4. Redimensionamento para limitar suas dimensões;
5. Compactação em JPEG;
6. Ajuste da qualidade conforme o tamanho;
7. Conversão para Base64;
8. Armazenamento local.

A compactação busca manter o arquivo de imagem dentro do limite de 500 KB antes da conversão para Base64.

Essa implementação permite selecionar imagens originalmente maiores, reduzindo a necessidade de compactação manual pelo usuário.

---

## 11. Identidade visual

A identidade visual do BabyRoutine utiliza uma paleta de cores suaves, com predominância de tons rosados e malva.

| Cor | Código hexadecimal |
|---|---|
| Rosa queimado | #B9778F |
| Rosa suave | #FFF8FA |
| Malva escuro | #513A46 |
| Malva médio | #745362 |

A proposta visual busca transmitir acolhimento, organização e simplicidade, proporcionando uma interface agradável para o acompanhamento da rotina infantil.

---

## 12. Instalação e execução local

### Pré-requisitos

- Flutter SDK compatível com a versão do Dart exigida;
- Git;
- Visual Studio Code ou outro editor;
- Navegador compatível com Flutter Web.

### Clonar o repositório

```bash
git clone https://github.com/Eugenia-Guedes/babyroutine.git
```

### Acessar o diretório

```bash
cd babyroutine
```

### Instalar as dependências

```bash
flutter pub get
```

### Verificar o ambiente

```bash
flutter doctor
```

### Executar no Microsoft Edge

```bash
flutter run -d edge --web-port 8085
```

### Executar no Google Chrome

```bash
flutter run -d chrome --web-port 8085
```

### Endereço local

```text
http://localhost:8085
```

---

## 13. Análise e testes

O Flutter disponibiliza ferramentas para análise estática e execução de testes automatizados.

### Análise estática

```bash
flutter analyze
```

### Execução dos testes disponíveis

```bash
flutter test
```

### Validações funcionais realizadas durante o desenvolvimento

- Cadastro e gerenciamento de perfis;
- Registro de atividades;
- Consulta ao histórico;
- Seleção de fotos;
- Compactação de imagens maiores que 500 KB;
- Persistência das fotos após o fechamento da aplicação;
- Execução no Microsoft Edge;
- Acesso pelo Safari no iPhone;
- Compilação da versão Web;
- Publicação no Firebase Hosting.

---

## 14. Publicação no Firebase Hosting

A aplicação está hospedada no Firebase Hosting.

### Aplicação publicada

https://babyroutine-c7a34.web.app

### Gerar a versão de produção

```bash
flutter build web --release
```

Os arquivos compilados são disponibilizados no diretório:

```text
build/web/
```

### Publicar uma atualização

Com o Firebase CLI instalado e uma conta autorizada no projeto Firebase:

```bash
firebase login
firebase deploy --only hosting
```

A publicação permite disponibilizar novas versões da aplicação sem exigir a distribuição de arquivos de instalação aos usuários.

---

## 15. Instalação no iPhone

O BabyRoutine pode ser adicionado à tela inicial do iPhone como uma aplicação Web.

1. Abrir o Safari;
2. Acessar o endereço da aplicação;
3. Selecionar o botão de compartilhamento;
4. Escolher a opção Adicionar à Tela de Início;
5. Confirmar a instalação.

Após esse procedimento, o aplicativo poderá ser acessado diretamente pelo ícone criado na tela inicial.

---

## 16. Desafios técnicos e soluções

| Desafio | Solução ou abordagem |
|---|---|
| Gerenciamento de múltiplos bebês | Identificadores individuais para cada perfil |
| Separação das atividades | Chaves de armazenamento específicas por bebê |
| Persistência dos registros | Shared Preferences e serialização JSON |
| Compatibilidade com dispositivos móveis | Flutter Web e PWA |
| Imagens com tamanho elevado | Redimensionamento e compactação automática |
| Persistência das fotos | Conversão para Base64 e armazenamento local |
| Organização do código | Separação entre telas e serviços |
| Bloqueio de arquivos durante a compilação no OneDrive | Utilização de um diretório local de desenvolvimento |
| Disponibilização da aplicação | Firebase Hosting |
| Controle das alterações | Git e GitHub |
| Risco de perda de dados locais | Exportação e restauração de backups JSON |

---

## 17. Segurança e privacidade

O projeto foi estruturado para manter os registros dos usuários no armazenamento local da aplicação.

O arquivo `.gitignore` foi configurado para evitar o versionamento de arquivos temporários, caches, backups pessoais e determinados arquivos de credenciais.

O repositório contém o código-fonte da aplicação, e não os registros pessoais armazenados pelos usuários em seus navegadores.

A versão atual não implementa autenticação de usuários, sincronização em nuvem ou criptografia específica dos registros locais.

---

## 18. Melhorias futuras

- [ ] Backup automático externo;
- [ ] Autenticação de usuários;
- [ ] Integração com Cloud Firestore;
- [ ] Sincronização entre dispositivos;
- [ ] Compartilhamento de informações entre responsáveis;
- [ ] Cadastro de medicamentos;
- [ ] Controle de doses e horários;
- [ ] Notificações de medicamentos;
- [ ] Notificações com a aplicação fechada;
- [ ] Ampliação da cobertura de testes automatizados;
- [ ] Melhorias de acessibilidade;
- [ ] Avaliação da distribuição em lojas de aplicativos.

---

## 19. Conhecimentos aplicados

O desenvolvimento do BabyRoutine permitiu aplicar conhecimentos relacionados a:

- Programação em Dart;
- Desenvolvimento de interfaces com Flutter;
- Programação orientada a objetos;
- Gerenciamento de estado;
- Programação assíncrona;
- Manipulação de arquivos;
- Serialização e desserialização JSON;
- Persistência local;
- Processamento de imagens;
- Organização e modularização de código;
- Desenvolvimento Web;
- Progressive Web Apps;
- Controle de versão;
- Hospedagem e publicação de software;
- Documentação técnica;
- Validação funcional.

---

## 20. Conclusão

O BabyRoutine representa a aplicação prática dos conhecimentos adquiridos durante o curso de Sistemas para Internet.

O projeto demonstra como tecnologias de desenvolvimento multiplataforma podem ser utilizadas para solucionar necessidades reais, proporcionando uma ferramenta de organização e acompanhamento da rotina infantil.

A aplicação encontra-se publicada na Web e possui uma estrutura que permite sua evolução contínua, com possibilidades de integração a serviços em nuvem, notificações e novas funcionalidades.

---

## 21. Autoria

**Eugenia Guedes**

- Curso: Sistemas para Internet
- Instituição: UNIESP
- Ano: 2026
- GitHub: [Eugenia-Guedes](https://github.com/Eugenia-Guedes)

---

<div align="center">

**BabyRoutine — Versão 1.0.0**

Tecnologia a serviço do cuidado infantil.

Desenvolvido com Flutter e Dart.

Projeto acadêmico — 2026.

</div>