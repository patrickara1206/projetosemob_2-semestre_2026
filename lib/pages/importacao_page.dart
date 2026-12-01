
import 'package:flutter/material.dart';

import '../services/importacao_service.dart';

class ImportacaoPage extends StatefulWidget {
  const ImportacaoPage({super.key});

  @override
  State<ImportacaoPage> createState() => _ImportacaoPageState();
}

class _ImportacaoPageState extends State<ImportacaoPage> {
  String tipo = 'operacao';
  String mes = '2026-08';
  String tipoPeriodo = 'mensal';

  bool carregandoHtml = false;
  bool carregandoZip = false;

  String? mensagem;
  bool sucesso = false;
  bool temPendencias = false;

  Map<String, dynamic>? progresso;

  bool get carregando => carregandoHtml || carregandoZip;

  Future<void> importar() async {
    setState(() {
      carregandoHtml = true;
      mensagem = null;
      sucesso = false;
      temPendencias = false;
      progresso = null;
    });

    try {
      final resultado = await ImportacaoService().enviarArquivo(
        tipo: tipo,
        mes: mes,
        tipoPeriodo: tipoPeriodo,
      );

      if (!mounted) return;

      final mensagemFinal =
          'Importação concluída com sucesso! '
          '${resultado['registros']} registros importados.';

      setState(() {
        sucesso = true;
        mensagem = mensagemFinal;
      });

      _mostrarNotificacao(mensagemFinal, true);
    } catch (erro) {
      if (!mounted) return;

      final texto = erro.toString().replaceFirst('Exception: ', '');

      setState(() {
        sucesso = false;
        mensagem = texto;
      });

      _mostrarNotificacao(texto, false);
    } finally {
      if (mounted) {
        setState(() {
          carregandoHtml = false;
        });
      }
    }
  }

  Future<void> importarZip() async {
    setState(() {
      carregandoZip = true;
      mensagem = null;
      sucesso = false;
      temPendencias = false;
      progresso = null;
    });

    try {
      final inicial = await ImportacaoService().iniciarZip();

      if (!mounted) return;

      final jobId = inicial['job_id']?.toString();

      if (jobId == null || jobId.isEmpty) {
        throw Exception('Importação não iniciada.');
      }

      setState(() {
        progresso = inicial;
      });

      var falhasConsecutivas = 0;

      while (mounted) {
        await Future<void>.delayed(
          const Duration(seconds: 1),
        );

        if (!mounted) return;

        Map<String, dynamic> atual;

        try {
          atual = await ImportacaoService().consultarZip(jobId);
          falhasConsecutivas = 0;
        } catch (erro) {
          falhasConsecutivas++;

          if (falhasConsecutivas >= 5) {
            throw Exception(
              'Não foi possível consultar o progresso. '
              'A importação pode continuar no servidor. '
              'Detalhes: $erro',
            );
          }

          continue;
        }

        if (!mounted) return;

        setState(() {
          progresso = atual;
        });

        final status = atual['status']?.toString();

        if (status == 'processando') {
          continue;
        }

        final importados =
            (atual['arquivos_importados'] as num?)?.toInt() ?? 0;

        final erros =
            (atual['arquivos_com_erro'] as num?)?.toInt() ?? 0;

        final ignorados =
            (atual['arquivos_ignorados'] as num?)?.toInt() ?? 0;

        final registros =
            (atual['total_registros'] as num?)?.toInt() ?? 0;

        final concluido =
            status == 'concluido' ||
            status == 'concluido_com_problemas';

        final tudoCerto =
            status == 'concluido' &&
            erros == 0 &&
            ignorados == 0;

        final mensagemFinal = concluido
            ? tudoCerto
                ? 'Importação concluída com sucesso! '
                  '$importados arquivos importados e '
                  '$registros registros adicionados.'
                : 'Importação concluída com pendências. '
                  '$importados arquivos importados, '
                  '$erros com erro e '
                  '$ignorados ignorados.'
            : 'Falha na importação: '
              '${atual['erro'] ?? 'Status desconhecido: $status'}';

        setState(() {
          sucesso = tudoCerto;
          temPendencias = concluido && !tudoCerto;
          mensagem = mensagemFinal;
        });

        _mostrarNotificacao(
          mensagemFinal,
          tudoCerto,
          pendencias: temPendencias,
        );

        break;
      }
    } catch (erro) {
      if (!mounted) return;

      final texto = erro.toString().replaceFirst(
        'Exception: ',
        '',
      );

      setState(() {
        sucesso = false;
        temPendencias = false;
        mensagem = texto;
      });

      _mostrarNotificacao(texto, false);
    } finally {
      if (mounted) {
        setState(() {
          carregandoZip = false;
        });
      }
    }
  }

  void _mostrarNotificacao(
    String texto,
    bool concluido, {
    bool pendencias = false,
  }) {
    if (!mounted) return;

    final cor = concluido
        ? Colors.green.shade700
        : pendencias
            ? Colors.orange.shade800
            : Colors.red.shade700;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 8),
          behavior: SnackBarBehavior.floating,
          backgroundColor: cor,
          content: Row(
            children: [
              Icon(
                concluido
                    ? Icons.check_circle
                    : pendencias
                        ? Icons.warning_amber_rounded
                        : Icons.error_outline,
                color: Colors.white,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  texto,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  Widget _mensagemFinal(BuildContext context) {
    if (mensagem == null) {
      return const SizedBox.shrink();
    }

    final cores = Theme.of(context).colorScheme;

    final cor = sucesso
        ? Colors.green
        : temPendencias
            ? Colors.orange
            : cores.error;

    final icone = sucesso
        ? Icons.check_circle
        : temPendencias
            ? Icons.warning_amber_rounded
            : Icons.error_outline;

    final titulo = sucesso
        ? 'Importação concluída'
        : temPendencias
            ? 'Importação concluída com pendências'
            : 'Problema na importação';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cores.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: cor.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icone,
            color: cor,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: cor,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  mensagem!,
                  style: TextStyle(
                    fontSize: 14,
                    color: cores.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _painelProgresso(BuildContext context) {
    if (progresso == null) {
      return const SizedBox.shrink();
    }

    final cores = Theme.of(context).colorScheme;

    final total =
        (progresso!['arquivos_encontrados'] as num?)?.toInt() ?? 0;

    final processados =
        (progresso!['arquivos_processados'] as num?)?.toInt() ?? 0;

    final importados =
        (progresso!['arquivos_importados'] as num?)?.toInt() ?? 0;

    final erros =
        (progresso!['arquivos_com_erro'] as num?)?.toInt() ?? 0;

    final ignorados =
        (progresso!['arquivos_ignorados'] as num?)?.toInt() ?? 0;

    final registros =
        (progresso!['total_registros'] as num?)?.toInt() ?? 0;

    final status = progresso!['status']?.toString();

    final finalizado =
        status == 'concluido' ||
        status == 'concluido_com_problemas' ||
        status == 'erro';

    final percentual = total > 0
        ? (processados / total).clamp(0.0, 1.0).toDouble()
        : 0.0;

    final resultados = progresso!['resultados'] as List? ?? [];

    final pendencias = resultados.where((item) {
      if (item is! Map) return false;
      return item['status'] != 'sucesso';
    }).toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cores.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: cores.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.folder_zip_outlined,
                color: cores.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Progresso da importação',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Text(
                '${(percentual * 100).round()}%',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: cores.primary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          LinearProgressIndicator(
            value: percentual,
            minHeight: 10,
            borderRadius: BorderRadius.circular(6),
          ),

          const SizedBox(height: 12),

          Text(
            '$processados de $total arquivos processados',
            style: TextStyle(
              color: cores.onSurfaceVariant,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            finalizado
                ? 'Processamento finalizado.'
                : 'Processamento em andamento...',
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: cores.onSurface,
            ),
          ),

          const SizedBox(height: 16),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Chip(
                avatar: const Icon(
                  Icons.check_circle_outline,
                  size: 18,
                ),
                label: Text('$importados importados'),
              ),
              Chip(
                avatar: const Icon(
                  Icons.error_outline,
                  size: 18,
                ),
                label: Text('$erros erros'),
              ),
              Chip(
                avatar: const Icon(
                  Icons.info_outline,
                  size: 18,
                ),
                label: Text('$ignorados ignorados'),
              ),
              Chip(
                avatar: const Icon(
                  Icons.storage_outlined,
                  size: 18,
                ),
                label: Text('$registros registros'),
              ),
            ],
          ),

          if (pendencias.isNotEmpty) ...[
            const SizedBox(height: 20),

            Text(
              'Arquivos com pendências',
              style: Theme.of(context).textTheme.titleSmall,
            ),

            const SizedBox(height: 12),

            for (final item in pendencias)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 18,
                      color: Colors.orange.shade700,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${item['arquivo'] ?? 'Arquivo'}: '
                        '${item['mensagem'] ?? item['motivo'] ?? 'Não processado'}',
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(
        MediaQuery.sizeOf(context).width < 600 ? 16 : 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Importar dados',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Selecione o tipo de relatório, '
            'o mês de referência, o período '
            'e escolha se deseja importar um HTML '
            'ou um arquivo ZIP com vários relatórios.',
          ),

          const SizedBox(height: 32),

          const Text('Tipo de relatório'),

          const SizedBox(height: 8),

          DropdownButton<String>(
            value: tipo,
            items: const [
              DropdownMenuItem(
                value: 'operacao',
                child: Text('Operação geral'),
              ),
              DropdownMenuItem(
                value: 'fcv',
                child: Text('FCV'),
              ),
              DropdownMenuItem(
                value: 'faixa_horaria',
                child: Text('Faixa horária'),
              ),
              DropdownMenuItem(
                value: 'linhas',
                child: Text('Linhas'),
              ),
              DropdownMenuItem(
                value: 'resumo_faixa_horaria',
                child: Text('Resumo por faixa horária'),
              ),
              DropdownMenuItem(
                value: 'viagens',
                child: Text('Viagens'),
              ),
              DropdownMenuItem(
                value: 'viagens_nao_iniciadas',
                child: Text('Viagens não iniciadas'),
              ),
              DropdownMenuItem(
                value: 'viagens_nao_realizadas',
                child: Text('Viagens não realizadas'),
              ),
              DropdownMenuItem(
                value: 'viagens_nao_terminadas',
                child: Text('Viagens não terminadas'),
              ),
              DropdownMenuItem(
                value: 'passageiros',
                child: Text('Passageiros'),
              ),
              DropdownMenuItem(
                value: 'financeiro',
                child: Text('Saldos / Financeiro'),
              ),
            ],
            onChanged: carregando
                ? null
                : (valor) {
                    if (valor != null) {
                      setState(() {
                        tipo = valor;
                        mensagem = null;
                        progresso = null;
                      });
                    }
                  },
          ),

          const SizedBox(height: 24),

          const Text('Mês'),

          const SizedBox(height: 8),

          DropdownButton<String>(
            value: mes,
            items: const [
              DropdownMenuItem(
                value: '2026-07',
                child: Text('Julho/2026'),
              ),
              DropdownMenuItem(
                value: '2026-08',
                child: Text('Agosto/2026'),
              ),
              DropdownMenuItem(
                value: '2026-09',
                child: Text('Setembro/2026'),
              ),
            ],
            onChanged: carregando
                ? null
                : (valor) {
                    if (valor != null) {
                      setState(() {
                        mes = valor;
                        mensagem = null;
                        progresso = null;
                      });
                    }
                  },
          ),

          const SizedBox(height: 24),

          const Text('Período do relatório'),

          const SizedBox(height: 8),

          DropdownButton<String>(
            value: tipoPeriodo,
            items: const [
              DropdownMenuItem(
                value: 'mensal',
                child: Text('Mensal'),
              ),
              DropdownMenuItem(
                value: 'quinzenal',
                child: Text('Quinzenal'),
              ),
            ],
            onChanged: carregando
                ? null
                : (valor) {
                    if (valor != null) {
                      setState(() {
                        tipoPeriodo = valor;
                        mensagem = null;
                        progresso = null;
                      });
                    }
                  },
          ),

          const SizedBox(height: 32),

          ElevatedButton.icon(
            onPressed: carregando ? null : importar,
            icon: carregandoHtml
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.upload_file),
            label: Text(
              carregandoHtml
                  ? 'Importando...'
                  : 'Selecionar e importar HTML',
            ),
          ),

          const SizedBox(height: 16),

          ElevatedButton.icon(
            onPressed: carregando ? null : importarZip,
            icon: carregandoZip
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.folder_zip_outlined),
            label: Text(
              carregandoZip
                  ? 'Importando...'
                  : 'Selecionar e importar ZIP',
            ),
          ),

          if (carregandoZip && progresso == null) ...[
            const SizedBox(height: 16),
            const LinearProgressIndicator(),
            const SizedBox(height: 8),
            const Text(
              'Enviando e preparando o ZIP...',
            ),
          ],

          if (mensagem != null) ...[
            const SizedBox(height: 24),
            _mensagemFinal(context),
          ],

          if (progresso != null) ...[
            const SizedBox(height: 24),
            _painelProgresso(context),
          ],
        ],
      ),
    );
  }
}
