import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/repositories/repositories.dart';
import '../../providers/app_providers.dart';
import '../../widgets/common/ui_kit.dart';

class CompanyDashboardScreen extends ConsumerStatefulWidget {
  const CompanyDashboardScreen({super.key});

  @override
  ConsumerState<CompanyDashboardScreen> createState() =>
      _CompanyDashboardScreenState();
}

class _CompanyDashboardScreenState
    extends ConsumerState<CompanyDashboardScreen> {
  final _titleController = TextEditingController();
  final _ticketsController = TextEditingController(text: '1000');
  final _rewardNameController = TextEditingController();
  final _rewardQtyController = TextEditingController(text: '100');
  final _rewardWeightController = TextEditingController(text: '20');
  RewardType _rewardType = RewardType.points;
  String? _selectedCampaignId;
  bool _busy = false;
  String? _statsText;

  @override
  void dispose() {
    _titleController.dispose();
    _ticketsController.dispose();
    _rewardNameController.dispose();
    _rewardQtyController.dispose();
    _rewardWeightController.dispose();
    super.dispose();
  }

  Future<void> _createCampaign(String companyId) async {
    setState(() => _busy = true);
    try {
      final campaign =
          await ref.read(companyRepositoryProvider).createCampaign(
                companyId: companyId,
                title: _titleController.text.trim().isEmpty
                    ? 'Nouvelle campagne'
                    : _titleController.text.trim(),
                totalTickets: int.tryParse(_ticketsController.text) ?? 1000,
                description: 'Campagne créée depuis ScratchWin',
              );
      setState(() => _selectedCampaignId = campaign.id);
      ref.invalidate(myCompaniesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Campagne créée : ${campaign.title}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addReward() async {
    final campaignId = _selectedCampaignId;
    if (campaignId == null) return;
    setState(() => _busy = true);
    try {
      await ref.read(companyRepositoryProvider).addReward(
            campaignId: campaignId,
            name: _rewardNameController.text.trim().isEmpty
                ? 'Lot points'
                : _rewardNameController.text.trim(),
            type: _rewardType,
            quantity: int.tryParse(_rewardQtyController.text) ?? 100,
            weight: double.tryParse(_rewardWeightController.text) ?? 20,
            valuePoints: _rewardType == RewardType.points ? 50 : null,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lot ajouté avec poids de probabilité')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _loadStats() async {
    final campaignId = _selectedCampaignId ?? 'camp-orange';
    setState(() => _busy = true);
    try {
      final stats =
          await ref.read(companyRepositoryProvider).campaignStats(campaignId);
      setState(() {
        _statsText =
            'Total ${stats.ticketsTotal} · Grattés ${stats.ticketsScratched} · '
            'Gains ${stats.ticketsWon} · Taux ${stats.winRate}% · '
            'Restants ${stats.remainingTickets}';
      });
    } catch (e) {
      setState(() => _statsText = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final companies = ref.watch(myCompaniesProvider);

    return GradientScaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Espace entreprise'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Text(
            'Campagnes · lots · probabilités · statistiques',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 18),
          companies.when(
            data: (list) {
              final companyId = list.isNotEmpty ? list.first.id : 'co-orange';
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    list.isNotEmpty ? list.first.name : 'Entreprise démo',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 20),
                  const SectionHeader(title: 'Créer une campagne'),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _titleController,
                    decoration:
                        const InputDecoration(hintText: 'Titre de la campagne'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _ticketsController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration:
                        const InputDecoration(hintText: 'Nombre de tickets'),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: _busy ? null : () => _createCampaign(companyId),
                    child: const Text('Créer (brouillon)'),
                  ),
                  const SizedBox(height: 28),
                  const SectionHeader(title: 'Définir un lot'),
                  const SizedBox(height: 10),
                  Text(
                    'Campagne cible : ${_selectedCampaignId ?? 'camp-orange (stats)'}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _rewardNameController,
                    decoration: const InputDecoration(hintText: 'Nom du lot'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<RewardType>(
                    value: _rewardType,
                    items: RewardType.values
                        .map(
                          (t) => DropdownMenuItem(
                            value: t,
                            child: Text(t.labelFr),
                          ),
                        )
                        .toList(),
                    onChanged: (v) =>
                        setState(() => _rewardType = v ?? RewardType.points),
                    decoration: const InputDecoration(labelText: 'Type'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _rewardQtyController,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(hintText: 'Quantité'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _rewardWeightController,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(hintText: 'Poids %'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _busy ? null : _addReward,
                    child: const Text('Ajouter le lot'),
                  ),
                  const SizedBox(height: 28),
                  const SectionHeader(title: 'Tableau de bord'),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: _busy ? null : _loadStats,
                    child: const Text('Charger les statistiques'),
                  ),
                  if (_statsText != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(_statsText!),
                    ),
                  ],
                ],
              );
            },
            loading: () => const CircularProgressIndicator(color: AppColors.gold),
            error: (e, _) => Text('$e'),
          ),
        ],
      ),
    );
  }
}
