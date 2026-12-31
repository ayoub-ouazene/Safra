// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get liveAcquiring => 'Recherche de votre position actuelle…';

  @override
  String get livePending => 'En attente de position';

  @override
  String get liveMap => 'Carte des voyageurs';

  @override
  String get liveMapHint =>
      'Voir les voyageurs présents qui partagent leur position';

  @override
  String get liveOffer => 'Proposer le partage de position';

  @override
  String get liveOfferHint =>
      'Facultatif. Disponible uniquement pendant le voyage après le pointage.';

  @override
  String get liveConsent => 'Autoriser le partage de ma position avec l’agence';

  @override
  String get liveConsentHint =>
      'Facultatif. Activez le partage depuis votre billet après le pointage, pendant le voyage. Seul votre téléphone partage sa position. Arrêtez à tout moment.';

  @override
  String get liveStart => 'Partager ma position';

  @override
  String get liveExplain =>
      'L’agence voit votre position même si vous verrouillez votre téléphone ou retirez Safra des applications récentes. Arrêtez le partage ici ou depuis la notification. Il prend fin avec le voyage.';

  @override
  String get liveActive => 'Partage de position activé';

  @override
  String get liveNotification => 'Partage de votre position avec l’agence';

  @override
  String get liveStop => 'Arrêter le partage';

  @override
  String get livePermission =>
      'Autorisez la localisation et les notifications pour pouvoir arrêter le partage à tout moment.';

  @override
  String get liveDisabled => 'Activez la localisation du téléphone.';

  @override
  String get liveSettings => 'Paramètres';

  @override
  String get liveBusy => 'Arrêtez d’abord le partage pour votre autre voyage.';

  @override
  String get liveError =>
      'Partage impossible. Actualisez votre billet et réessayez.';

  @override
  String get liveSharing => 'Partage actif';

  @override
  String get liveOff => 'Sans partage';

  @override
  String get liveEmpty => 'Aucune position récente partagée.';

  @override
  String get liveRosterError =>
      'Impossible d’actualiser les positions. Vérifiez votre connexion.';

  @override
  String get liveUnavailable =>
      'La carte nécessite un voyage en cours et un forfait Pro actif.';

  @override
  String get liveRecenter => 'Voir tout le groupe';

  @override
  String get liveAsOf => 'Dernière mise à jour';

  @override
  String get liveMeters => 'm';

  @override
  String get tripUseTemplate => 'Utiliser comme modèle';

  @override
  String get tripTemplateError => 'Impossible de créer le brouillon.';

  @override
  String get tripDatesPending => 'Dates à définir';

  @override
  String get tripMapUseCenter => 'Placer le repère au centre';

  @override
  String get tripMapAdjusted => 'Repère déplacé';

  @override
  String get reviewsTitle => 'Avis sur l’agence';

  @override
  String get reviewsEmpty => 'Aucun avis pour le moment';

  @override
  String get reviewAction => 'Évaluer cette agence';

  @override
  String get reviewEdit => 'Modifier votre avis';

  @override
  String get reviewComment => 'Commentaire public (facultatif)';

  @override
  String get reviewError => 'Impossible de charger les avis.';

  @override
  String get reviewSaveError => 'Impossible d’enregistrer votre avis.';

  @override
  String get reviewNext => 'Avis suivants';

  @override
  String get reviewPrevious => 'Avis précédents';

  @override
  String reviewSummary(String average, String count) {
    return '$average/5 · Avis : $count';
  }

  @override
  String reviewStars(String count) {
    return '$count étoiles sur 5';
  }

  @override
  String get tripMapDeparture => 'Lieu précis de départ';

  @override
  String get tripMapDestination => 'Lieu précis de destination';

  @override
  String get tripMapSelect => 'Placer un repère sur la carte';

  @override
  String get tripMapEdit => 'Modifier le repère';

  @override
  String get tripMapRemove => 'Supprimer le repère';

  @override
  String get tripMapConfirm => 'Confirmer le repère';

  @override
  String get tripMapView => 'Voir sur la carte';

  @override
  String get tripMapDirections => 'Obtenir l’itinéraire';

  @override
  String get tripMapProvided => 'Lieu précis renseigné';

  @override
  String get tripMapNoPin => 'Aucun repère';

  @override
  String get tripMapLoading => 'Chargement de la carte…';

  @override
  String get tripMapUnavailable =>
      'La carte est indisponible. Votre emplacement enregistré est conservé.';

  @override
  String get tripMapTapHint =>
      'Touchez la carte pour placer ou déplacer le repère.';

  @override
  String get tripMapLaunchFailed => 'Impossible d’ouvrir le lien.';

  @override
  String get checkinOfflineAvailable => 'Pointage hors ligne disponible';

  @override
  String get checkinOfflineNotPrepared => 'Pointage hors ligne non préparé';

  @override
  String get checkinOfflineExpired =>
      'La liste enregistrée est périmée. Reconnectez-vous pour l’actualiser.';

  @override
  String checkinOfflineRefreshed(String date) {
    return 'Liste actualisée le $date';
  }

  @override
  String get checkinOfflinePrepare => 'Préparer le pointage hors ligne';

  @override
  String get checkinOfflineRefresh => 'Actualiser la liste hors ligne';

  @override
  String checkinOfflineRosterCount(int count, int total) {
    return 'Confirmés par le serveur lors de l’enregistrement : $count sur $total';
  }

  @override
  String get checkinOfflineRecorded =>
      'Enregistré sur cet appareil · synchronisation en attente';

  @override
  String get checkinOfflineDuplicate => 'Déjà pointé selon cet appareil';

  @override
  String get checkinOfflineUnavailable =>
      'Connectez-vous pour pointer en direct ou actualiser la liste hors ligne.';

  @override
  String get checkinSyncNow => 'Synchroniser le pointage';

  @override
  String checkinSyncPending(int count) {
    return 'En attente de synchronisation : $count';
  }

  @override
  String checkinSyncCompleted(int count) {
    return 'Synchronisations réussies : $count';
  }

  @override
  String checkinSyncConflicts(int count) {
    return 'Conflits de synchronisation : $count';
  }

  @override
  String get checkinSyncRetry =>
      'La synchronisation a échoué. Les pointages en attente sont conservés.';

  @override
  String get checkinSyncTripUnavailable =>
      'Ce voyage n’est plus accessible à ce compte.';

  @override
  String get checkinSyncAttendanceChanged =>
      'Le pointage a été annulé sur le serveur après l’enregistrement de cette liste.';

  @override
  String get checkinLocalStorageError =>
      'Impossible d’accéder aux données de pointage hors ligne sur cet appareil.';

  @override
  String get publishedCoverCurrent => 'Photo de couverture actuelle';

  @override
  String get publishedCoverPreview =>
      'Aperçu de la nouvelle photo de couverture';

  @override
  String get publishedCoverChoose => 'Choisir une photo de couverture';

  @override
  String get publishedCoverDiscard => 'Annuler le remplacement';

  @override
  String get publishedCoverUploading =>
      'Téléversement de la photo de couverture…';

  @override
  String get publishedCoverInvalid =>
      'Choisissez une image JPEG, PNG ou WebP valide de 10 Mo maximum.';

  @override
  String get publishedCoverReview =>
      'Remplacer la photo de couverture publiée.';

  @override
  String get publishedCoverUploadFailed =>
      'Impossible d’enregistrer la photo de couverture. Vous pouvez réessayer avec l’image sélectionnée.';

  @override
  String get publishedTripEdit => 'Modifier les détails du voyage';

  @override
  String get publishedTripEditHint =>
      'Modifiez ce voyage publié. Les tarifs, les places, les réservations et le formulaire d’inscription restent tels que convenus. Les dates et heures sont indiquées à l’heure d’Algérie (UTC+1).';

  @override
  String get publishedTripDescription => 'Description du voyage';

  @override
  String get publishedTripDeparture => 'Date et heure de départ';

  @override
  String get publishedTripReturn => 'Date et heure de retour';

  @override
  String get publishedTripDepartureWilaya => 'Wilaya de départ';

  @override
  String get publishedTripDepartureCity => 'Ville de départ';

  @override
  String get publishedTripMeetingPoint => 'Point de rendez-vous au départ';

  @override
  String get publishedTripDestinationWilaya => 'Wilaya de destination';

  @override
  String get publishedTripDestinationCity => 'Ville de destination';

  @override
  String get publishedTripDestinationLocation => 'Lieu de destination';

  @override
  String get publishedTripReview => 'Vérifier les modifications';

  @override
  String get publishedTripNotify =>
      'Safra informera les voyageurs concernés de ces modifications.';

  @override
  String publishedTripPrevious(String value) {
    return 'Avant : $value';
  }

  @override
  String publishedTripUpdatedValue(String value) {
    return 'Après : $value';
  }

  @override
  String get publishedTripNoChanges => 'Aucune modification à enregistrer.';

  @override
  String get publishedTripRequired => 'Saisissez une valeur.';

  @override
  String get publishedTripDateInvalid =>
      'Choisissez un départ à venir et un retour à la même heure ou après le départ.';

  @override
  String get publishedTripTooLong =>
      'Une expédition peut durer jusqu’à 365 jours calendaires.';

  @override
  String get publishedTripOffline =>
      'Connectez-vous à Internet pour modifier ce voyage.';

  @override
  String get publishedTripConflict =>
      'Ce voyage a changé pendant votre modification. Rechargez-le pour consulter les détails actuels.';

  @override
  String get publishedTripReload => 'Recharger le voyage';

  @override
  String get publishedTripIneligible =>
      'Vous pouvez uniquement modifier un voyage publié dont le départ est à venir.';

  @override
  String get publishedTripOperationsLocked =>
      'Les dates, heures et lieux sont verrouillés dès le début de l’enregistrement des voyageurs.';

  @override
  String get publishedTripLoadFailed =>
      'Impossible de charger le voyage publié. Réessayez une fois connecté.';

  @override
  String get publishedTripSaveFailed =>
      'Impossible d’enregistrer la modification du voyage. Réessayez.';

  @override
  String get publishedTripSaved => 'Détails du voyage mis à jour.';

  @override
  String get publishedTripNotificationTitle => 'Voyage modifié';

  @override
  String publishedTripNotificationBody(String trip, String fields) {
    return 'Le voyage $trip a été modifié. Changements : $fields. Ouvrez la notification pour consulter les détails.';
  }

  @override
  String publishedTripNotificationGeneric(String trip) {
    return 'Ouvrez la notification pour consulter les dernières informations sur le voyage $trip.';
  }

  @override
  String get calendarAdd => 'Ajouter à Google Agenda';

  @override
  String get calendarConnect =>
      'Connectez-vous à Safra pour vérifier votre réservation avant d’ouvrir Google Agenda.';

  @override
  String get calendarVerifyFailed =>
      'Safra n’a pas pu vérifier cette réservation. Réessayez.';

  @override
  String get calendarNoLongerConfirmed =>
      'Seules les réservations confirmées peuvent être ajoutées à Google Agenda.';

  @override
  String get calendarInvalidTrip =>
      'Des dates et heures de départ et de retour valides sont nécessaires pour Google Agenda.';

  @override
  String get calendarLaunchFailed =>
      'Impossible d’ouvrir Google Agenda. Vérifiez qu’un navigateur est disponible, puis réessayez.';

  @override
  String calendarTripDetails(String url) {
    return 'Informations à jour sur le voyage dans Safra\n$url';
  }

  @override
  String get profilePhotoAdd => 'Ajouter une photo';

  @override
  String get profilePhotoChange => 'Changer la photo';

  @override
  String get profilePhotoCamera => 'Prendre une photo';

  @override
  String get profilePhotoGallery => 'Choisir dans la galerie';

  @override
  String get profilePhotoRemove => 'Supprimer la photo ajoutée';

  @override
  String get profilePhotoUse => 'Utiliser cette photo';

  @override
  String get profilePhotoPreview => 'Aperçu de la photo de profil';

  @override
  String get profilePhotoSaving => 'Enregistrement de la photo…';

  @override
  String get profilePhotoSaved => 'Photo de profil mise à jour';

  @override
  String get profilePhotoRemoved => 'Photo de profil supprimée';

  @override
  String get profilePhotoError =>
      'Impossible de modifier la photo. Vérifiez votre connexion et réessayez.';

  @override
  String get profilePhotoInvalid =>
      'Impossible d’ouvrir cette photo. Choisissez une autre image.';

  @override
  String get profilePhotoPermission =>
      'L’appareil photo ou la galerie est inaccessible. Vérifiez les autorisations de Safra dans les réglages du téléphone.';

  @override
  String get profilePhotoTooLarge =>
      'Cette photo est trop volumineuse. Choisissez une autre image.';

  @override
  String get registrationDefaultQuestions => 'Questions par défaut';

  @override
  String get registrationDefaultQuestionsHelp =>
      'Safra inclut automatiquement ces questions non modifiables. Vous n’avez pas besoin de les ajouter à nouveau.';

  @override
  String get registrationPrimaryName => 'Nom complet du participant principal';

  @override
  String get registrationPrimaryPhone =>
      'Numéro de téléphone du participant principal';

  @override
  String get registrationCompanionName => 'Nom complet de l’accompagnant';

  @override
  String get registrationCompanionRequired =>
      'Obligatoire pour les accompagnants';

  @override
  String get registrationCustomQuestions => 'Questions personnalisées';

  @override
  String get registrationCustomQuestionMinimum =>
      'Ajoutez au moins une question personnalisée pour enregistrer ou publier le formulaire.';

  @override
  String get registrationPreviewHelp =>
      'Essayez les questions personnalisées ici. Cet aperçu n’enregistre aucune réponse et n’envoie aucun fichier.';

  @override
  String get registrationBookingQuestions => 'Questions pour la réservation';

  @override
  String get registrationPrimaryQuestions =>
      'Questions pour le participant principal';

  @override
  String get registrationCompanionPreview => 'Étape des accompagnants';

  @override
  String get registrationCompanionPreviewHelp =>
      'Ces questions s’affichent pour chaque accompagnant ajouté par le voyageur.';

  @override
  String get tripShareTitle => 'Partager le voyage';

  @override
  String get tripShareDescription =>
      'Invitez des voyageurs grâce au lien du voyage';

  @override
  String get tripShareFailed => 'Impossible de partager ce voyage. Réessayez.';

  @override
  String get reservationConflictActive =>
      'Vous avez déjà une réservation pour ce voyage.';

  @override
  String get reservationConflictView => 'Voir la réservation existante';

  @override
  String get reservationConflictKey =>
      'Cette tentative de réservation concerne un autre voyage. Vos réponses sont toujours ici. Revenez aux détails du voyage avant de démarrer une nouvelle demande.';

  @override
  String get reservationConflictState =>
      'Le statut de votre réservation a changé pendant la demande. Consultez vos réservations ou réessayez.';

  @override
  String get recoveryForgotAction => 'Mot de passe oublié ?';

  @override
  String get recoveryForgotTitle => 'Vous avez oublié votre mot de passe ?';

  @override
  String get recoveryForgotInstructions =>
      'Saisissez l’adresse e-mail que vous utilisez pour Safra.';

  @override
  String get recoverySendLink => 'Envoyer le lien de réinitialisation';

  @override
  String get recoverySending => 'Demande du lien de réinitialisation…';

  @override
  String get recoveryLinkRequested =>
      'Si votre compte est éligible, nous vous enverrons un e-mail de réinitialisation. Consultez votre boîte de réception et vos courriers indésirables.';

  @override
  String recoveryResendIn(int seconds) {
    return 'Renvoyer un lien dans $seconds s';
  }

  @override
  String get recoveryBackToSignIn => 'Retour à la connexion';

  @override
  String get recoveryResetTitle => 'Réinitialisez votre mot de passe';

  @override
  String get recoveryResetInstructions =>
      'Choisissez un nouveau mot de passe pour votre compte Safra.';

  @override
  String get recoveryNewPassword => 'Nouveau mot de passe';

  @override
  String get recoveryConfirmPassword => 'Confirmer le nouveau mot de passe';

  @override
  String get recoveryShowConfirmation =>
      'Afficher la confirmation du mot de passe';

  @override
  String get recoveryHideConfirmation =>
      'Masquer la confirmation du mot de passe';

  @override
  String get recoveryResetAction => 'Réinitialiser le mot de passe';

  @override
  String get recoveryResetting => 'Réinitialisation de votre mot de passe…';

  @override
  String get recoveryInvalidLink =>
      'Ce lien de réinitialisation est invalide ou a expiré.';

  @override
  String get recoveryInvalidLinkInstructions =>
      'Demandez un nouveau lien pour continuer.';

  @override
  String get recoveryRequestNewLink => 'Demander un nouveau lien';

  @override
  String get recoveryInvalidPassword =>
      'Vérifiez votre nouveau mot de passe et réessayez.';

  @override
  String get recoveryInvalidInput =>
      'Vérifiez les informations saisies et réessayez.';

  @override
  String get recoveryUnavailable =>
      'La réinitialisation du mot de passe est temporairement indisponible. Réessayez plus tard.';

  @override
  String get recoveryNetworkError =>
      'Vérifiez votre connexion Internet et réessayez.';

  @override
  String get recoveryFailed =>
      'Nous n’avons pas pu traiter votre demande. Réessayez.';

  @override
  String get recoveryPasswordChanged =>
      'Votre mot de passe a été réinitialisé. Connectez-vous avec votre nouveau mot de passe.';

  @override
  String get expeditionArchived => 'Archivée';

  @override
  String get expeditionTitle => 'Expédition';

  @override
  String get expeditionCheckInformation =>
      'Vérifiez les informations de l’expédition';

  @override
  String get expeditionOneServicePerLine => 'Un service par ligne';

  @override
  String get expeditionPrepareTitle => 'Préparer l’expédition';

  @override
  String get expeditionNewTitle => 'Nouvelle expédition';

  @override
  String get expeditionLogistics => 'Logistique et prestations';

  @override
  String get expeditionPreparationProgress => 'État de préparation';

  @override
  String get expeditionPrepareOptions => 'Préparez votre expédition';

  @override
  String get expeditionTripInformation => 'Informations sur l’expédition';

  @override
  String get expeditionCoverImage => 'Photo de couverture';

  @override
  String get expeditionRegistrationForm => 'Formulaire d’inscription';

  @override
  String get expeditionComplete => 'Terminé';

  @override
  String get expeditionAddCover => 'Ajoutez une photo de couverture publique';

  @override
  String get expeditionPublishForm => 'Publiez un formulaire d’inscription';

  @override
  String get expeditionReviewed => 'Aperçu consulté';

  @override
  String get expeditionOptional => 'Consultation conseillée, facultative';

  @override
  String get expeditionReadinessUnavailable =>
      'Impossible de vérifier les conditions de publication. Réessayez.';

  @override
  String get expeditionConnectToPublish =>
      'Connectez-vous à Internet pour publier.';

  @override
  String get expeditionChecking => 'Vérification…';

  @override
  String get expeditionStatusUnavailable => 'État indisponible';

  @override
  String get expeditionPublishing => 'Publication…';

  @override
  String get expeditionSaveAndExit => 'Enregistrer et quitter';

  @override
  String get expeditionParticipantManagement => 'Gestion des participants';

  @override
  String get expeditionManagement => 'Gestion de l’expédition';

  @override
  String get expeditionUpdateLogistics =>
      'Consultez ou modifiez les détails de l’expédition';

  @override
  String get expeditionCoverImageTitle => 'Photo de couverture';

  @override
  String get expeditionCoverImageDescription =>
      'Ajoutez ou changez la photo de votre expédition';

  @override
  String get expeditionViewLogistics => 'Consultez les détails enregistrés';

  @override
  String get expeditionPublishFailed =>
      'Impossible de publier l’expédition. Réessayez.';

  @override
  String get expeditionRequirementsChanged =>
      'Vérifiez la photo de couverture et le formulaire publié, puis réessayez.';

  @override
  String get expeditionOccupancyUnavailable =>
      'Occupation indisponible. Réessayez.';

  @override
  String expeditionRoute(String departure, String destination) {
    return 'De $departure à $destination';
  }

  @override
  String expeditionDateRange(String start, String end, String duration) {
    return '$start – $end · $duration';
  }

  @override
  String expeditionCapacity(int capacity) {
    return 'Capacité $capacity';
  }

  @override
  String expeditionConfirmedSeats(int occupied, int capacity) {
    return '$occupied places confirmées sur $capacity';
  }

  @override
  String expeditionOccupancy(int percent) {
    return 'Occupation $percent %';
  }

  @override
  String get expeditionDraftPreview =>
      'Aperçu d’une expédition non publiée. Les voyageurs ne peuvent pas encore réserver.';

  @override
  String get expeditionListingPreview =>
      'Aperçu de la fiche publique pour l’agence.';

  @override
  String get expeditionReadOnlyLogistics =>
      'Les détails sont en lecture seule après l’étape du brouillon.';

  @override
  String get expeditionManageCover => 'Gérer la photo de couverture';

  @override
  String get expeditionCoverUnavailable =>
      'Impossible de charger la photo de couverture. Réessayez.';

  @override
  String get expeditionUnsavedChanges => 'Modifications non enregistrées';

  @override
  String get expeditionUnsavedChangesBody =>
      'Enregistrer vos modifications avant de quitter ?';

  @override
  String get expeditionContinueEditing => 'Continuer la modification';

  @override
  String get expeditionDiscardChanges => 'Ignorer les modifications';

  @override
  String get expeditionDraftSaved => 'Brouillon enregistré';

  @override
  String get language => 'Langue';

  @override
  String get useDeviceLanguage => 'Langue de l’appareil';

  @override
  String get english => 'English';

  @override
  String get french => 'Français';

  @override
  String get arabic => 'العربية';

  @override
  String get back => 'Retour';

  @override
  String get explore => 'Explorer';

  @override
  String get bookings => 'Réservations';

  @override
  String get alerts => 'Alertes';

  @override
  String get profile => 'Profil';

  @override
  String get home => 'Accueil';

  @override
  String get trips => 'Voyages';

  @override
  String get settings => 'Paramètres de l’appareil';

  @override
  String get uiThereIsNotEnoughCapacityForThis =>
      'Il n\'y a pas assez de capacité pour cette demande.';

  @override
  String get ui1Day => '1 jour';

  @override
  String get ui1Trip => '1 voyage';

  @override
  String get uiA => 'Un';

  @override
  String get uiActive => 'actif';

  @override
  String get uiActiveTrips => 'Voyages actifs';

  @override
  String get uiActiveTrips2 => 'Voyages actifs';

  @override
  String get uiAddAtLeastOneQuestion => 'Ajoutez au moins une question.';

  @override
  String get uiAddCompanion => 'Ajouter un compagnon';

  @override
  String get uiAddQuestionField => 'Ajouter un champ de question';

  @override
  String get uiAddress => 'Adresse';

  @override
  String get uiAgencyName => 'Nom de l\'agence';

  @override
  String get uiAgencyPortal => 'Portail de l\'agence';

  @override
  String get uiAgencyProfile => 'Profil de l\'agence';

  @override
  String get uiAll => 'tout';

  @override
  String get uiAll2 => 'Tout';

  @override
  String get uiAllMyReservations => 'Toutes mes réservations';

  @override
  String get uiAllowCompanions => 'Autoriser les compagnons';

  @override
  String get uiAlreadyHaveAnAccountSignIn =>
      'Vous avez déjà un compte ? Connectez-vous';

  @override
  String get uiAnAgencySessionIsRequired => 'Une session d’agence est requise.';

  @override
  String get uiAnnouncementPublished => 'Annonce publiée';

  @override
  String get uiAnnouncementTitle => 'Titre de l\'annonce';

  @override
  String get uiAnnouncementsCouldNotBeLoadedCheckYour =>
      'Les annonces n\'ont pas pu être chargées. Vérifiez votre connexion et l\'accès à la réservation confirmée.';

  @override
  String get uiAny => 'N\'importe lequel';

  @override
  String get uiAnyDestination => 'N\'importe quelle destination';

  @override
  String get uiAnyWilaya => 'Toute wilaya';

  @override
  String get uiAppliesTo => 'S\'applique à';

  @override
  String get uiApplyFilters => 'Appliquer des filtres';

  @override
  String get uiApprove => 'Approuver';

  @override
  String get uiApproveCancellation => 'Approuver l\'annulation';

  @override
  String get uiApproveCancellation2 => 'Approuver l\'annulation ?';

  @override
  String get uiApproved => 'approuvé';

  @override
  String get uiApproving => 'Approuver...';

  @override
  String get uiApr => 'avril';

  @override
  String get uiAr => 'ar';

  @override
  String get uiAtLeast12Characters => 'Au moins 12 caractères';

  @override
  String get uiAtLeast6Characters => 'Au moins 6 caractères';

  @override
  String get uiAttachAFile => 'Joindre un fichier';

  @override
  String get uiAug => 'Août';

  @override
  String get uiAvailable => 'Disponible';

  @override
  String get uiAvailablePlaces => 'Places disponibles';

  @override
  String get uiBackToWelcome => 'Retour à l\'accueil';

  @override
  String get uiBody => 'corps';

  @override
  String get uiBooking => 'Réservation';

  @override
  String get uiBooking2 => 'réservation';

  @override
  String get uiBothStartAndEndDatesAreRequired =>
      'Les dates de début et de fin sont obligatoires.';

  @override
  String get uiBroadcastAnnouncement => 'Annonce diffusée';

  @override
  String get uiBroadcastTripAnnouncement => 'Annonce de voyage diffusée';

  @override
  String get uiBuildYourNextExpedition =>
      'CONSTRUISEZ VOTRE PROCHAINE EXPÉDITION';

  @override
  String get uiCalculatedAutomaticallyIncludingBothDates =>
      'Calculé automatiquement, incluant les deux dates.';

  @override
  String get uiCancel => 'Annuler';

  @override
  String get uiCancelRequest => 'Annuler la demande';

  @override
  String get uiCancelTrip => 'Annuler le voyage';

  @override
  String get uiCancelTrip2 => 'Annuler le voyage ?';

  @override
  String get uiCancellationApproved => 'Annulation approuvée';

  @override
  String get uiCancellationRequested => 'Annulation demandée';

  @override
  String get uiCancelled => 'annulé';

  @override
  String get uiCancelled2 => 'Annulé';

  @override
  String get uiCapacity => 'capacité';

  @override
  String get uiCapacity2 => 'Capacité';

  @override
  String get uiCapacityRemaining => 'Capacité restante';

  @override
  String get uiCategories => 'catégories';

  @override
  String get uiCategory => 'Catégorie';

  @override
  String get uiCategory2 => 'catégorie';

  @override
  String get uiChangeInformation => 'Modifier les informations';

  @override
  String get uiChooseACoverImage => 'Choisissez une image de couverture';

  @override
  String get uiChooseADifferentAccountType =>
      'Choisissez un autre type de compte';

  @override
  String get uiChooseADifferentImage => 'Choisissez une autre image';

  @override
  String get uiChooseAJpegPngOrWebpImage =>
      'Choisissez une image JPEG, PNG ou WEBP jusqu\'à 10 Mo.';

  @override
  String get uiChooseAPermittedPdfOrImageFile =>
      'Choisissez un fichier PDF ou image autorisé.';

  @override
  String get uiChooseAnAvailableOption => 'Choisissez une option disponible.';

  @override
  String get uiChooseAnOption => 'Choisissez une option';

  @override
  String get uiChooseAvailableOptions => 'Choisissez les options disponibles.';

  @override
  String get uiChooseDate => 'Choisir une date';

  @override
  String get uiChooseFile => 'Choisir un fichier';

  @override
  String get uiChooseImage => 'Choisir une image';

  @override
  String get uiChooseTheExperienceThatFitsYourJourney =>
      'Choisissez l\'expérience qui correspond à votre voyage.';

  @override
  String get uiChooseYourDateOfBirth => 'Choisissez votre date de naissance';

  @override
  String get uiChooseYourWilaya => 'Choisissez votre wilaya';

  @override
  String get uiCity => 'ville';

  @override
  String get uiCity2 => 'Ville';

  @override
  String get uiClearSearch => 'Effacer la recherche';

  @override
  String get uiCode => 'coder';

  @override
  String get uiCompanyDetails => 'Détails de l\'entreprise';

  @override
  String get uiCompleteTheTripInformationBeforePublishingDrafts =>
      'Complétez les informations du voyage avant de publier. Les brouillons peuvent être mis à jour ultérieurement.';

  @override
  String get uiCompleted => 'terminé';

  @override
  String get uiConfigureRequiredAndOptionalTravelerFields =>
      'Configurez les champs de voyageur obligatoires et facultatifs.';

  @override
  String get uiConfigureTravelerQuestions =>
      'Configurer les questions des voyageurs';

  @override
  String get uiConfirm => 'Confirmer';

  @override
  String get uiConfirm2 => 'confirmer';

  @override
  String get uiConfirmFromWaitingList => 'Confirmer depuis la liste d\'attente';

  @override
  String get uiConfirmPassword => 'Confirmer le mot de passe';

  @override
  String get uiConfirmWaitingTraveler => 'Confirmer le voyageur en attente ?';

  @override
  String get uiConfirmed => 'confirmé';

  @override
  String get uiConfirmed2 => 'Confirmé';

  @override
  String get uiConfirmedTravelersInRecentReservations => 'Voyageurs confirmés';

  @override
  String get uiConfirmedTravelersWillBeNotified =>
      'Les voyageurs confirmés seront informés.';

  @override
  String get uiContactEmail => 'E-mail de contact';

  @override
  String get uiContactPhone => 'Téléphone de contact';

  @override
  String get uiContinueToParticipants => 'Continuer vers les participants';

  @override
  String get uiCouldNotSignOutOnDevice =>
      'Impossible de se déconnecter de cet appareil. Réessayez.';

  @override
  String get uiCouldNotLoadTripsCheckYourConnection =>
      'Impossible de charger les voyages. Vérifiez votre connexion et réessayez.';

  @override
  String get uiCouldNotMarkNotificationsAsReadPlease =>
      'Impossible de marquer les notifications comme lues. Veuillez réessayer.';

  @override
  String get uiCouldNotReadTheSelectedImage =>
      'Impossible de lire l\'image sélectionnée.';

  @override
  String get uiCouldNotUpdateReservationReviewRequiredAnswers =>
      'Impossible de mettre à jour la réservation. Vérifiez les réponses requises et réessayez.';

  @override
  String get uiCoverImageUploaded => 'Image de couverture téléchargée';

  @override
  String get uiCreateANewTrip => 'Créer un nouveau voyage';

  @override
  String get uiCreateAgencyAccount => 'Créer un compte d\'agence';

  @override
  String get uiCreateAnAccount => 'Créer un compte';

  @override
  String get uiCreateAnAgencyAccount => 'Créer un compte d\'agence';

  @override
  String get uiCreateAndPublishExpeditionsReviewReservationsAnd =>
      'Créez et publiez des expéditions, examinez les réservations et gérez les voyageurs.';

  @override
  String get uiCreateDraft => 'Créer un brouillon';

  @override
  String get uiCreateNewExpedition => 'Créer une nouvelle expédition';

  @override
  String get uiCreatePassword => 'Créer un mot de passe';

  @override
  String get uiCreateTravelerAccount => 'Créer un compte voyageur';

  @override
  String get uiCreateTrip => 'Créer un voyage';

  @override
  String get uiCreateYourSafraAccount => 'Créez votre compte Safra';

  @override
  String get uiCreateYourTravelerAccountToDiscoverTrips =>
      'Créez votre compte voyageur pour découvrir des voyages et conserver chaque demande au même endroit.';

  @override
  String get uiCurrentTripDetailsUnavailableReservationDetailsAbove =>
      'Les détails du voyage actuel ne sont pas disponibles ; Les détails de réservation ci-dessus sont toujours disponibles.';

  @override
  String get uiDate => 'rendez-vous';

  @override
  String get uiDateOfBirth => 'Date de naissance';

  @override
  String get uiDatesPriceAvailability => 'Dates, prix et disponibilité';

  @override
  String get uiDec => 'décembre';

  @override
  String get uiDecision => 'décision';

  @override
  String get uiDeparture => 'départ';

  @override
  String get uiDeparture2 => 'Départ';

  @override
  String get uiDepartureWilaya => 'Départ Wilaya';

  @override
  String get uiDepartureWilaya2 => 'Wilaya de départ';

  @override
  String get uiDescription => 'descriptif';

  @override
  String get uiDescription2 => 'Descriptif';

  @override
  String get uiDestination => 'destination';

  @override
  String get uiDestination2 => 'Destination';

  @override
  String get uiDestinationWilaya => 'Destination wilaya';

  @override
  String get uiDetails => 'Détails';

  @override
  String get uiDiscoverAlgeriaTogether => 'DÉCOUVREZ L\'ALGÉRIE ENSEMBLE';

  @override
  String get uiDiscoverAndShareYourNextExpedition =>
      'Découvrez et partagez votre prochaine expédition';

  @override
  String get uiDiscoverExpeditionsBookTripsManageReservationsAnd =>
      'Découvrez des expéditions, réservez des voyages, gérez les réservations et recevez des mises à jour.';

  @override
  String get uiDraft => 'brouillon';

  @override
  String get uiDuration => 'durée';

  @override
  String get uiDuration2 => 'Durée';

  @override
  String get uiDurationInDays => 'Durée en jours';

  @override
  String get uiEachParticipant => 'Chaque participant';

  @override
  String get uiEditFormQuestions => 'Modifier les questions du formulaire';

  @override
  String get uiEditProfile => 'Modifier le profil';

  @override
  String get uiEditRequest => 'Modifier la demande';

  @override
  String get uiEditTrip => 'Modifier le voyage';

  @override
  String get uiEditTripLogisticsInclusions =>
      'Modifier la logistique du voyage et les inclusions';

  @override
  String get uiEditingKeepsTheSameParticipantsAndForm =>
      'La modification conserve les mêmes participants et la même version du formulaire. L\'agence examinera vos informations mises à jour.';

  @override
  String get uiEmail => 'email';

  @override
  String get uiEmailAddress => 'Adresse e-mail';

  @override
  String get uiEn => 'fr';

  @override
  String get uiEndDateMustNotBeBeforeThe =>
      'La date de fin ne doit pas être antérieure à la date de début.';

  @override
  String get uiEnds => 'Se termine';

  @override
  String get uiEnterAFullName => 'Entrez un nom complet.';

  @override
  String get uiEnterALongerAnswer => 'Entrez une réponse plus longue';

  @override
  String get uiEnterATitleAndMessage => 'Saisissez un titre et un message.';

  @override
  String get uiEnterAValidAlgerianPhoneNumber =>
      'Entrez un numéro de téléphone algérien valide';

  @override
  String get uiEnterAValidEmailAddress => 'Entrez une adresse e-mail valide';

  @override
  String get uiEnterAValidEmailAddress2 => 'Entrez une adresse e-mail valide.';

  @override
  String get uiEnterAValidInternationalPhoneNumber =>
      'Entrez un numéro de téléphone international valide';

  @override
  String get uiEnterAValidNumber => 'Entrez un numéro valide.';

  @override
  String get uiEnterAnAnswer => 'Entrez une réponse';

  @override
  String get uiEnterValidCapacity => 'Saisissez une capacité valide.';

  @override
  String get uiEnterYourAgencyName => 'Entrez le nom de votre agence';

  @override
  String get uiEnterYourFullName => 'Entrez votre nom complet.';

  @override
  String get uiEnterYourPassword => 'Entrez votre mot de passe';

  @override
  String get uiError => 'erreur';

  @override
  String get uiExpeditionsCannotExceed365Days =>
      'Les expéditions ne peuvent excéder 365 jours.';

  @override
  String get uiExploreAlgeria => 'Explorez l\'Algérie';

  @override
  String get uiFeatured => 'en vedette';

  @override
  String get uiFeb => 'Février';

  @override
  String get uiFieldType => 'Type de champ';

  @override
  String get uiFields => 'champs';

  @override
  String get uiFile => 'fichier';

  @override
  String get uiFilterTrips => 'Filtrer les voyages';

  @override
  String get uiFilterTrips2 => 'Filtrer les voyages';

  @override
  String get uiFindAndManageYourExpeditions =>
      'Recherchez et gérez vos expéditions';

  @override
  String get uiFirstName => 'Prénom';

  @override
  String get uiFolder => 'dossier';

  @override
  String get uiFormBuilder => 'Générateur de formulaires';

  @override
  String get uiFormPreview => 'Aperçu du formulaire';

  @override
  String get uiFormTitle => 'Titre du formulaire';

  @override
  String get uiFr => 'fr';

  @override
  String get uiFull => 'Plein';

  @override
  String get uiFullName => 'Nom complet';

  @override
  String get uiFullName2 => 'Nom complet *';

  @override
  String get uiGoodMorning => 'Bonjour';

  @override
  String get uiHereIsWhatIsHappeningWithYour =>
      'Voici ce qui se passe avec vos expéditions.';

  @override
  String get uiHidePassword => 'Masquer le mot de passe';

  @override
  String get uiHomeCity => 'Ville de résidence';

  @override
  String get uiHomeCityOptional => 'Ville de résidence (facultatif)';

  @override
  String get uiHowSafraWorks => 'Comment fonctionne Safra';

  @override
  String get uiIConfirmTheseDetailsAreAccurate =>
      'Je confirme que ces détails sont exacts';

  @override
  String get uiId => 'identifiant';

  @override
  String get uiImage => 'photo';

  @override
  String get uiImportantUpdate => 'Mise à jour importante';

  @override
  String get uiIncluded => 'Inclus';

  @override
  String get uiIncludedServices => 'Services inclus';

  @override
  String get uiIndividualReservationsOnly =>
      'Réservations individuelles uniquement';

  @override
  String get uiInfo => 'infos';

  @override
  String get uiInstructions => 'mode d\'emploi';

  @override
  String get uiInstructions2 => 'Instructions';

  @override
  String get uiInsufficientCapacity => 'INSUFFICIENT_CAPACITY';

  @override
  String get uiJan => 'janvier';

  @override
  String get uiJoinTheJourney => 'Rejoignez le voyage';

  @override
  String get uiJpeg => 'jpeg';

  @override
  String get uiJpegPngOrWebpUpTo10 => 'JPEG, PNG ou WEBP · jusqu\'à 10 Mo';

  @override
  String get uiJpg => 'jpg';

  @override
  String get uiJul => 'juillet';

  @override
  String get uiJun => 'juin';

  @override
  String get uiKeepReservation => 'Garder la réservation';

  @override
  String get uiKeepReservation2 => 'Garder la réservation';

  @override
  String get uiKeepTravelersInformedWithAClearTrip =>
      'Tenez les voyageurs informés grâce à une annonce de voyage claire.';

  @override
  String get uiKeepTrip => 'Conserver le voyage';

  @override
  String get uiKeepYourExpeditionInformationAndRegistrationForms =>
      'Gardez vos informations d’expédition et vos formulaires d’inscription à jour avant de les publier.';

  @override
  String get uiLabel => 'étiquette';

  @override
  String get uiLastName => 'Nom de famille';

  @override
  String get uiLeaveWaitingList => 'Quitter la liste d\'attente';

  @override
  String get uiLetATravelerRegisterAdditionalParticipants =>
      'Laissez un voyageur inscrire des participants supplémentaires.';

  @override
  String get uiLiveTripServiceIsNotEnabledStart =>
      'Le service de voyage en direct n\'est pas activé. Démarrez le backend et activez le mode API.';

  @override
  String get uiLocalPreferenceForThisAppSessionOnly =>
      'Préférence locale pour cette session d\'application uniquement. N\'active pas la livraison push et ne modifie pas votre boîte de réception.';

  @override
  String get uiLogOut => 'Se déconnecter';

  @override
  String get uiLogOut2 => 'Se déconnecter';

  @override
  String get uiLogOutOfSafra => 'Se déconnecter de Safra ?';

  @override
  String get uiManageExpedition => 'Gérer l\'expédition';

  @override
  String get uiMar => 'mars';

  @override
  String get uiMarkAllAsRead => 'Marquer tout comme lu';

  @override
  String get uiMarkAsUrgent => 'Marquer comme urgent';

  @override
  String get uiMax => 'maximum';

  @override
  String get uiMaximumParticipantsPerReservation =>
      'Nombre maximum de participants par réservation';

  @override
  String get uiMay => 'mai';

  @override
  String get uiMessageToAcceptedTravelers => 'Message aux voyageurs acceptés';

  @override
  String get uiMin => 'min';

  @override
  String get uiMostAvailable => 'Le plus disponible';

  @override
  String get uiMyExpeditions => 'Mes expéditions';

  @override
  String get uiMyReservations => 'Mes réservations';

  @override
  String get uiName => 'nom';

  @override
  String get uiNewQuestion => 'Nouvelle question';

  @override
  String get uiNewToSafraCreateAnAccount =>
      'Nouveau chez Safra ? Créer un compte';

  @override
  String get uiNoAlertsYet => 'Aucune alerte pour l\'instant.';

  @override
  String get uiNoAnnouncementsHaveBeenPublishedForThis =>
      'Aucune annonce n\'a été publiée pour ce voyage.';

  @override
  String get uiNoConfirmedParticipantsYet =>
      'Aucun participant confirmé pour l\'instant.';

  @override
  String get uiNoPriceRangeAvailableYet =>
      'Aucune fourchette de prix disponible pour l\'instant';

  @override
  String get uiNoPublishedRegistrationFormIsAvailable =>
      'Aucun formulaire d\'inscription publié n\'est disponible.';

  @override
  String get uiNoReservationRequestsFound =>
      'Aucune demande de réservation trouvée.';

  @override
  String get uiNoReservationRequestsYet =>
      'Aucune demande de réservation pour l\'instant.';

  @override
  String get uiNoReservationsInThisCategoryYet =>
      'Aucune réservation dans cette catégorie pour l\'instant.';

  @override
  String get uiNoTripsMatchYourSearch =>
      'Aucun voyage ne correspond à votre recherche.';

  @override
  String get uiNoTripsYet => 'Pas encore de voyages.';

  @override
  String get uiNoTripsYetCreateYourFirstTrip =>
      'Pas encore de voyages. Créez votre premier voyage.';

  @override
  String get uiNotIncluded => 'Non inclus';

  @override
  String get uiNotProvided => 'Non fourni';

  @override
  String get uiNotificationPreference => 'Préférence de notification';

  @override
  String get pushCopyTestToken => 'Copier le jeton de test Firebase';

  @override
  String get pushTestTokenCopied => 'Jeton de test Firebase copi?.';

  @override
  String get pushNotifications => 'Notifications push';

  @override
  String get pushReminderTitle => 'Gardez le fil avec Safra';

  @override
  String get pushReminderAction => 'Activer les notifications';

  @override
  String get pushReminderTraveler =>
      'Recevez une alerte dès que l’agence répond à votre demande ou partage des nouvelles du voyage.';

  @override
  String get pushReminderAgency =>
      'Recevez une alerte pour chaque nouvelle demande de réservation ou d’annulation.';

  @override
  String get pushNotificationsDescription =>
      'Recevez les mises à jour des réservations et des voyages sur cet appareil.';

  @override
  String get pushPermissionBlocked =>
      'Les notifications sont bloquées. Activez-les dans les paramètres de votre appareil.';

  @override
  String get pushSettingsError =>
      'Impossible de modifier les paramètres de notification. Réessayez.';

  @override
  String get uiNotifications => 'Notifications';

  @override
  String get uiNotificationsCouldNotBeLoadedCheckYour =>
      'Les notifications n\'ont pas pu être chargées. Vérifiez votre connexion et votre statut de connexion.';

  @override
  String get uiNov => 'novembre';

  @override
  String get uiNumber => 'numéro';

  @override
  String get uiOccupancy0 => 'Occupation: 0%';

  @override
  String get uiOct => 'octobre';

  @override
  String get uiOfferOpenedSeatsToWaitingTravelersIn =>
      'Offrez des sièges ouverts aux voyageurs en attente dans l’ordre de la file d’attente.';

  @override
  String get uiOfficialOneWayUpdatesFromYourTrip =>
      'Mises à jour officielles à sens unique de votre organisateur de voyage. Aucune identité de participant n’est partagée.';

  @override
  String get uiOpenAnnouncementsFromAConfirmedReservationOr =>
      'Ouvrir les annonces d\'une réservation confirmée ou d\'une notification de voyage.';

  @override
  String get uiOptionalReason => 'Raison facultative';

  @override
  String get uiParticipant => 'participant';

  @override
  String get uiParticipants => 'participants';

  @override
  String get uiParticipants2 => 'Participants';

  @override
  String get uiParticipantsRoster => 'Liste des participants';

  @override
  String get uiParticipantsRoster2 => 'Liste des participants';

  @override
  String get uiPassword => 'Mot de passe';

  @override
  String get uiPasswordsMustMatch => 'Les mots de passe doivent correspondre';

  @override
  String get uiPdf => 'pdf';

  @override
  String get uiPending => 'En attente';

  @override
  String get uiPending2 => 'en attente';

  @override
  String get uiPendingRequestsInRecentReservations => 'Demandes en attente';

  @override
  String get uiPendingReview => 'En attente d\'examen';

  @override
  String get uiPhone => 'téléphone';

  @override
  String get uiPhone213 => 'Téléphone (+213…)';

  @override
  String get uiPhoneNumber => 'Numéro de téléphone';

  @override
  String get uiPhoneE164 => 'téléphone_e164';

  @override
  String get uiPlaceholder => 'espace réservé';

  @override
  String get uiPlaces => 'Lieux';

  @override
  String get uiPlanRequirements => 'Plan et exigences';

  @override
  String get uiPleaseCheckYourConnectionAndTryAgain =>
      'Veuillez vérifier votre connexion et réessayer.';

  @override
  String get uiPng => 'png';

  @override
  String get uiPremium => 'prime';

  @override
  String get uiPreview => 'Aperçu';

  @override
  String get uiPreviewPublicListing => 'Aperçu de la liste publique';

  @override
  String get uiPrice => 'Prix';

  @override
  String get uiPriceDzd => 'Prix (DZD)';

  @override
  String get tripPriceRequired => 'Saisissez un prix.';

  @override
  String get tripPriceFormat =>
      'Saisissez un prix comme 1500,50, avec deux décimales au maximum.';

  @override
  String get tripPriceNegative => 'Le prix doit être positif ou nul.';

  @override
  String get tripPriceTooLarge =>
      'Le prix ne doit pas dépasser 9 999 999 999,99 DZD.';

  @override
  String get uiPricePerPerson => 'Prix par personne';

  @override
  String get uiPrice2 => 'Prix ↑';

  @override
  String get uiPrice3 => 'Prix ↓';

  @override
  String get uiPriceHighToLow => 'Prix : haut à bas';

  @override
  String get uiPriceLowToHigh => 'Prix : faible à élevé';

  @override
  String get uiPrimaryParticipantFullName =>
      'Nom complet du participant principal *';

  @override
  String get uiPrimaryTraveler => 'Voyageur principal';

  @override
  String get uiProfileDetailsAreUnavailableSignInOr =>
      'Les détails du profil ne sont pas disponibles. Connectez-vous ou vérifiez votre connexion.';

  @override
  String get uiProfileUpdated => 'Profil mis à jour';

  @override
  String get uiProfileWasNotSavedCheckYourConnection =>
      'Le profil n\'a pas été enregistré. Vérifiez votre connexion et réessayez.';

  @override
  String get uiPublicCoverImage => 'Image de couverture publique';

  @override
  String get uiPublishAnnouncement => 'Publier une annonce';

  @override
  String get uiPublishExpeditionsAndManageEveryTravelerRequest =>
      'Publiez des expéditions et gérez toutes les demandes des voyageurs en un seul endroit.';

  @override
  String get uiPublishRegistrationForm =>
      'Publier le formulaire d\'inscription';

  @override
  String get uiPublishTrip => 'Publier le voyage';

  @override
  String get uiPublished => 'publié';

  @override
  String get uiPublishedExpeditions => 'Expéditions publiées';

  @override
  String get uiPurpose => 'but';

  @override
  String get uiQuery => 'requête';

  @override
  String get uiQuestionLabel => 'Étiquette de question';

  @override
  String get uiRead => 'Lire';

  @override
  String get uiReason => 'raison';

  @override
  String get uiReasonForRejection => 'Motif du refus';

  @override
  String get uiRecentRequests => 'Demandes récentes';

  @override
  String get uiRefreshRequests => 'Actualiser les demandes';

  @override
  String get uiRegistrationCouldNotBeCompleted =>
      'L\'inscription n\'a pas pu être finalisée.';

  @override
  String get uiRegistrationForm => 'Formulaire d\'inscription';

  @override
  String get uiRegistrationFormBuilder =>
      'Générateur de formulaire d\'inscription';

  @override
  String get uiRegistrationFormPublished => 'Formulaire d\'inscription publié';

  @override
  String get uiRegistrationFormSaved => 'Formulaire d\'inscription enregistré';

  @override
  String get uiRegistrationQuestions => 'Questions d\'inscription';

  @override
  String get uiRegisterAsMe => 'M\'inscrire avec mon profil';

  @override
  String get uiReject => 'rejeter';

  @override
  String get uiReject2 => 'Rejeter';

  @override
  String get uiRejectWithReason => 'Rejeter avec raison';

  @override
  String get uiRejected => 'Rejeté';

  @override
  String get uiRejected2 => 'rejeté';

  @override
  String get uiRemoveCompanion => 'Supprimer un compagnon';

  @override
  String get uiRemoveFile => 'Supprimer le fichier';

  @override
  String get uiRemoveSelection => 'Supprimer la sélection';

  @override
  String get uiReplaceCover => 'Remplacer le couvercle';

  @override
  String get uiRequestAPlace => 'Demander une place';

  @override
  String get uiRequestCancellation => 'Demande d\'annulation';

  @override
  String get uiRequestCancellation2 => 'Demander l\'annulation';

  @override
  String get uiRequestCancellation3 => 'Demander une annulation ?';

  @override
  String get uiRequestSent => 'Demande envoyée';

  @override
  String get uiRequestUpdated => 'Demande mise à jour';

  @override
  String get uiRequests => 'Demandes';

  @override
  String get uiRequired => 'Obligatoire';

  @override
  String get uiRequirements => 'Exigences';

  @override
  String get uiReservationConfirmed => 'Réservation confirmée';

  @override
  String get uiReservationDetails => 'Détails de la réservation';

  @override
  String get uiReservationNotFound => 'Réservation non trouvée.';

  @override
  String get uiReservationRejected => 'Réservation rejetée';

  @override
  String get uiReservationRequest => 'Demande de réservation';

  @override
  String get uiReservationRequestSent => 'Demande de réservation envoyée';

  @override
  String get uiReservationStatusUpdated => 'Statut de réservation mis à jour';

  @override
  String get uiResetAllFilters => 'Réinitialiser tous les filtres';

  @override
  String get uiRetry => 'Réessayer';

  @override
  String get uiRetryLoadingWilayas => 'Réessayez de charger les wilayas';

  @override
  String get uiRetryReservationCheck =>
      'Réessayez la vérification de la réservation';

  @override
  String get uiReview => 'Examen';

  @override
  String get uiReviewParticipantRequests =>
      'Examiner les demandes des participants';

  @override
  String get uiReviewRequestsAndMakeDecisions =>
      'Examiner les demandes et prendre des décisions';

  @override
  String get uiReviewReservation => 'Examiner la réservation';

  @override
  String get uiReviewReservation2 => 'Vérifier la réservation';

  @override
  String get uiRoute => 'Itinéraire';

  @override
  String get uiSafra => 'Safra';

  @override
  String get uiSaveChanges => 'Enregistrer les modifications';

  @override
  String get uiSaveProfile => 'Enregistrer le profil';

  @override
  String get uiSaveQuestion => 'Enregistrer la question';

  @override
  String get uiSaveRegistrationForm =>
      'Enregistrer le formulaire d\'inscription';

  @override
  String get uiSavedCover => 'Couverture enregistrée';

  @override
  String get uiSavedCoverImageCouldNotBeDisplayed =>
      'L’image de couverture enregistrée n’a pas pu être affichée.';

  @override
  String get uiSaving => 'Sauvegarde…';

  @override
  String get uiSchedule => 'Calendrier';

  @override
  String get uiScheduleDetails => 'Détails du calendrier';

  @override
  String get uiSearch58Wilayas => 'Rechercher 58 Wilayas';

  @override
  String get uiSearchTravelerName => 'Rechercher le nom du voyageur...';

  @override
  String get uiSearchTravelerName2 => 'Rechercher le nom du voyageur…';

  @override
  String get uiSearchTrips => 'Rechercher des voyages';

  @override
  String get uiSearchTripsPlacesOrAgencies =>
      'Rechercher des voyages, des lieux ou des agences';

  @override
  String get uiSeeReservationDetails => 'Voir les détails de la réservation';

  @override
  String get uiSeeWhatTravelersWillSee =>
      'Découvrez ce que les voyageurs verront';

  @override
  String get uiSelectACategoryAndBothWilayas =>
      'Sélectionnez une catégorie et les deux Wilayas.';

  @override
  String get uiSelectADate => 'Sélectionnez une date';

  @override
  String get uiSelectStartAndEndDates =>
      'Sélectionnez les dates de début et de fin';

  @override
  String get uiSelectedCover => 'Couverture sélectionnée';

  @override
  String get uiSendAnUpdateToConfirmedTravelers =>
      'Envoyer une mise à jour aux voyageurs confirmés';

  @override
  String get uiSep => 'septembre';

  @override
  String get uiServices => 'Prestations';

  @override
  String get uiShowPassword => 'Afficher le mot de passe';

  @override
  String get uiSignIn => 'Connectez-vous';

  @override
  String get uiSignInToDiscoverExpeditionsOrManage =>
      'Connectez-vous pour découvrir des expéditions ou gérer celles que vous publiez.';

  @override
  String get uiSignInToRequestAPlaceOr =>
      'Connectez-vous pour demander une place ou vérifier votre réservation.';

  @override
  String get uiSignInToSeeYourReservations =>
      'Connectez-vous pour voir vos réservations.';

  @override
  String get uiSignature => 'signature';

  @override
  String get uiSigningOut => 'Déconnexion...';

  @override
  String get uiSoonest => 'Le plus tôt';

  @override
  String get uiSoonestDeparture => 'Départ le plus proche';

  @override
  String get uiSortTrips => 'Trier les voyages';

  @override
  String get uiStarts => 'Commence';

  @override
  String get uiStatus => 'statut';

  @override
  String get uiStatusHistory => 'Historique du statut';

  @override
  String get uiSubmitReservationRequest =>
      'Soumettre une demande de réservation';

  @override
  String get uiT => 'T';

  @override
  String get uiTargetExpeditionConfirmedTravelers =>
      'Expédition ciblée · voyageurs confirmés';

  @override
  String get uiText => 'texte';

  @override
  String get uiTextarea => 'zone de texte';

  @override
  String get uiTheAgencyReviewsWaitlistedRequestsAndChooses =>
      'L\'agence examine les demandes sur liste d\'attente et choisit les remplacements manuellement. Aucun siège n\'est attribué automatiquement.';

  @override
  String get uiTheLocalWilayaCatalogIsUnavailableOr =>
      'Le catalogue local de la Wilaya est indisponible ou incomplet.';

  @override
  String get uiTheRequestCouldNotBeSubmittedCheck =>
      'La demande n\'a pas pu être soumise. Vérifiez les réponses requises et les fichiers téléchargés, puis réessayez.';

  @override
  String get uiTheWaitingListIsEmpty => 'La liste d\'attente est vide.';

  @override
  String get uiTheWilayaCatalogCouldNotBeLoaded =>
      'Le catalogue de la wilaya n\'a pas pu être chargé.';

  @override
  String get uiThisFileExceedsTheQuestionSizeLimit =>
      'Ce fichier dépasse la taille limite des questions.';

  @override
  String get uiThisIsHowTravelersWillSeeAnd =>
      'C\'est ainsi que les voyageurs verront et rempliront le formulaire.';

  @override
  String get uiThisReservationWillBeCancelledImmediatelyAnd =>
      'Cette réservation sera annulée immédiatement et ne pourra pas être restaurée.';

  @override
  String get uiThisTripIsNotCurrentlyAvailable =>
      'Ce voyage n\'est pas disponible actuellement.';

  @override
  String get uiThisWillTriggerAnUrgentNotificationFor =>
      'Cela déclenchera une notification urgente pour les voyageurs.';

  @override
  String get uiTimestamp => 'horodatage';

  @override
  String get uiTitle => 'titre';

  @override
  String get uiTooManyFiles => 'Trop de fichiers.';

  @override
  String get uiTotal => 'Total';

  @override
  String get uiTravelAgency => 'Agence de voyages';

  @override
  String get uiTravelTogether => 'Voyager ensemble';

  @override
  String get uiTraveler => 'Voyageur';

  @override
  String get uiTraveler2 => 'voyageur';

  @override
  String get uiTravelerProfile => 'Profil du voyageur';

  @override
  String get uiTravelerRequest => 'Demande du voyageur';

  @override
  String get uiTravelerViewSimulator => 'Simulateur de vue des voyageurs';

  @override
  String get uiTravelersDiscoverMemorableTripsAgenciesCreateAnd =>
      'Les voyageurs découvrent des voyages mémorables. Les agences les créent et les gèrent. Safra rassemble les deux camps à travers l’Algérie.';

  @override
  String get uiTrip => 'voyage';

  @override
  String get uiTrip2 => 'Voyage';

  @override
  String get uiTripAnnouncements => 'Annonces de voyage';

  @override
  String get uiTripAnnouncements2 => 'Annonces de voyage';

  @override
  String get uiTripCancelled => 'Voyage annulé';

  @override
  String get uiTripDetails => 'Détails du voyage';

  @override
  String get uiTripDetailsUnavailable => 'Détails du voyage indisponibles';

  @override
  String get uiTripHasStarted => 'Le voyage a commencé';

  @override
  String get uiTripManagement => 'Gestion des voyages';

  @override
  String get uiTripMedia => 'Médias de voyage';

  @override
  String get uiTripNotFound => 'Voyage introuvable';

  @override
  String get uiTripPublished => 'Voyage publié';

  @override
  String get uiTripRegistration => 'Inscription au voyage';

  @override
  String get uiTripTitle => 'Titre du voyage';

  @override
  String get uiTripsPublishedByTravelAgencies =>
      'Voyages publiés par les agences de voyages';

  @override
  String get uiTryAgain => 'Réessayez';

  @override
  String get uiUnableToChangeReservationStatusPleaseTry =>
      'Impossible de modifier le statut de la réservation. Veuillez réessayer.';

  @override
  String get uiUnableToLeaveTheWaitingList =>
      'Impossible de quitter la liste d\'attente.';

  @override
  String get uiUnableToLoadReservationRetry =>
      'Impossible de charger la réservation. Réessayer';

  @override
  String get uiUnableToLoadReservationsCheckYourConnection =>
      'Impossible de charger les réservations. Vérifiez votre connexion et réessayez.';

  @override
  String get uiUnableToLoadTheAgencyRegistrationForm =>
      'Impossible de charger le formulaire d\'inscription de l\'agence.';

  @override
  String get uiUnableToLoadThisReservationPleaseSign =>
      'Impossible de charger cette réservation. Veuillez vous connecter ou réessayer.';

  @override
  String get uiUnableToLoadTripFiltersCheckYour =>
      'Impossible de charger les filtres de déclenchement. Vérifiez votre connexion et réessayez.';

  @override
  String get uiUnableToSignInPleaseTryAgain =>
      'Impossible de se connecter. Veuillez réessayer.';

  @override
  String get uiUnavailable => 'Indisponible';

  @override
  String get uiUnread => 'Non lu';

  @override
  String get uiUnverified => 'non vérifié';

  @override
  String get uiUpdateTripDetails => 'Mettre à jour les détails du voyage';

  @override
  String get uiUploadCover => 'Télécharger la couverture';

  @override
  String get uiUploadFailedCheckYourConnectionAndTry =>
      'Le téléchargement a échoué. Vérifiez votre connexion et réessayez.';

  @override
  String get uiUploading => 'Téléchargement...';

  @override
  String get uiUrl => 'URL';

  @override
  String get uiUseAValidDateInYyyyMm =>
      'Utilisez une date valide au format AAAA-MM-JJ.';

  @override
  String get uiUseAtLeast12Characters => 'Utilisez au moins 12 caractères';

  @override
  String get uiUseAtLeast6Characters => 'Utilisez au moins 6 caractères';

  @override
  String get uiUse6To128Characters => 'Utilisez entre 6 et 128 caractères';

  @override
  String get uiUseAtMost128Characters => 'Utilisez au maximum 128 caractères';

  @override
  String get uiUseAtMost160CharactersForYour =>
      'Utilisez au maximum 160 caractères pour votre nom complet';

  @override
  String get uiUseInternationalFormatForExample213555123456 =>
      'Utilisez le format international, par exemple +213555123456';

  @override
  String get uiUseInternationalFormatForExample2135551234562 =>
      'Utilisez le format international, par exemple +213555123456.';

  @override
  String get uiUseInternationalPhoneFormat =>
      'Utilisez le format téléphonique international.';

  @override
  String get uiValue => 'valeur';

  @override
  String get uiVerified => 'vérifié';

  @override
  String get uiViewAll => 'Voir tout';

  @override
  String get uiViewConfirmedTravelers => 'Afficher les voyageurs confirmés';

  @override
  String get uiViewTheFifoWaitingQueue => 'Afficher la file d\'attente FIFO';

  @override
  String get uiViewTripReservationDetails =>
      'Afficher les détails du voyage et de la réservation';

  @override
  String get uiVisibility => 'visibilité';

  @override
  String get uiWaitForUploadsToFinish => 'Attendez la fin des téléchargements.';

  @override
  String get uiWaitingList => 'Liste d\'attente';

  @override
  String get uiWaitingListQueue => 'File d\'attente sur liste d\'attente';

  @override
  String get uiWaitlisted => 'Sur liste d’attente';

  @override
  String get uiSingleChoice => 'Choix unique';

  @override
  String get uiMultipleChoice => 'Choix multiples';

  @override
  String get uiWaitlisted2 => 'sur liste d\'attente';

  @override
  String get uiWebp => 'webp';

  @override
  String get uiWebsite => 'Site Web';

  @override
  String get uiWebsiteUrl => 'URL du site Web';

  @override
  String get uiWelcomeBack => 'Bon retour';

  @override
  String get uiWhereToBegin => 'Par où commencer';

  @override
  String get uiWilaya => 'Wilaya';

  @override
  String get uiWilayaOfResidence => 'Wilaya de résidence';

  @override
  String get uiWilayas => 'wilayas';

  @override
  String get uiWithdraw => 'Retirer';

  @override
  String get uiWithdrawReservation => 'Annuler la réservation ?';

  @override
  String get uiYouHaveNoNotificationsYet =>
      'Vous n\'avez pas encore de notifications.';

  @override
  String get uiYouLeftTheWaitingList => 'Vous avez quitté la liste d’attente';

  @override
  String get uiYouExampleCom => 'vous@exemple.com';

  @override
  String get uiYourRequests => 'Vos demandes';

  @override
  String get uiYourReservationWillStayConfirmedUntilThe =>
      'Votre réservation restera confirmée jusqu\'à ce que l\'agence approuve votre demande d\'annulation.';

  @override
  String get uiYourSafraJourneyStartsHere => 'VOTRE VOYAGE SAFRA COMMENCE ICI';

  @override
  String get uiYourTrip => 'Votre voyage';

  @override
  String get tripCategorySahara => 'Sahara';

  @override
  String get tripCategoryHiking => 'Randonnée';

  @override
  String get tripCategoryCamping => 'Camping';

  @override
  String get tripCategoryCultural => 'Culture';

  @override
  String get tripCategoryBeach => 'Plage';

  @override
  String get tripCategoryFamily => 'Famille';

  @override
  String get tripCategorySchool => 'Scolaire';

  @override
  String get tripCategoryOthers => 'Autres';

  @override
  String tripCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voyages',
      one: '1 voyage',
    );
    return '$_temp0';
  }

  @override
  String dayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours',
      one: '1 jour',
    );
    return '$_temp0';
  }

  @override
  String travelerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voyageurs',
      one: '1 voyageur',
    );
    return '$_temp0';
  }

  @override
  String participantCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count participants',
      one: '1 participant',
    );
    return '$_temp0';
  }

  @override
  String spotCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places',
      one: '1 place',
    );
    return '$_temp0';
  }

  @override
  String placeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places',
      one: '1 place',
    );
    return '$_temp0';
  }

  @override
  String availablePlaces(int available, int total) {
    return '$available places disponibles sur $total';
  }

  @override
  String pricePerTraveler(String price) {
    return '$price DZD / voyageur';
  }

  @override
  String pricePerPerson(String price) {
    return '$price DZD / personne';
  }

  @override
  String pricePerTravelerLong(String price) {
    return '$price DZD par voyageur';
  }

  @override
  String companionNumber(int number) {
    return 'Accompagnant $number';
  }

  @override
  String goodMorningName(String name) {
    return 'Bonjour, $name';
  }

  @override
  String requestCount(int count) {
    return '$count demandes';
  }

  @override
  String confirmedTravelerCount(int count) {
    return '$count voyageurs confirmés';
  }

  @override
  String attachmentCount(int count) {
    return '$count pièces jointes envoyées';
  }

  @override
  String reservationReference(String code) {
    return 'Référence : $code';
  }

  @override
  String bookingReference(String code) {
    return 'Référence de réservation : $code';
  }

  @override
  String reservationStatus(String status) {
    return 'Statut : $status';
  }

  @override
  String agencyStatus(String status) {
    return 'Statut de l’agence : $status';
  }

  @override
  String departureRoute(String departure, String destination, int days) {
    return '$departure vers $destination · $days jours';
  }

  @override
  String placeAvailable(int count) {
    return '$count places restantes';
  }

  @override
  String meetingPoint(String location) {
    return 'Point de rendez-vous : $location';
  }

  @override
  String agencyNameLabel(String name) {
    return 'Agence : $name';
  }

  @override
  String destinationLabel(String name) {
    return 'Destination : $name';
  }

  @override
  String startsLabel(String date) {
    return 'Début : $date';
  }

  @override
  String endsLabel(String date) {
    return 'Fin : $date';
  }

  @override
  String durationLabel(int days) {
    return 'Durée : $days jours';
  }

  @override
  String pricePerTravelerLabel(String price) {
    return 'Prix par voyageur : $price DZD';
  }

  @override
  String fieldRequired(String field) {
    return 'Le champ $field est obligatoire.';
  }

  @override
  String minimumValue(String value) {
    return 'Minimum : $value';
  }

  @override
  String maximumValue(String value) {
    return 'Maximum : $value';
  }

  @override
  String minimumLength(int count) {
    return 'Saisissez au moins $count caractères.';
  }

  @override
  String maximumLength(int count) {
    return 'Saisissez au maximum $count caractères.';
  }

  @override
  String fileLimit(int count) {
    return 'Cette question accepte au maximum $count fichiers.';
  }

  @override
  String enterField(String field) {
    return 'Saisissez $field';
  }

  @override
  String selectField(String field) {
    return 'Sélectionnez $field';
  }

  @override
  String uploadedAttachment(int number) {
    return 'Pièce jointe envoyée $number';
  }

  @override
  String get enterFirstName => 'Saisissez votre prénom';

  @override
  String get enterLastName => 'Saisissez votre nom';

  @override
  String get newExpeditionStep => 'Nouvelle expédition (1/3)';

  @override
  String get helpBody =>
      'Safra met en relation les voyageurs et les organisateurs de voyages en Algérie.\n\nLes demandes de réservation sont examinées manuellement par l’agence. Les demandes en attente ne réservent pas de places.\n\nLes voyageurs confirmés peuvent lire les annonces de leur voyage. Il n’y a pas de discussion entre participants.\n\nSafra ne traite pas les paiements ni les remboursements dans l’application.\n\nLa modification du profil nécessite une connexion. Vous pouvez activer les notifications push dans les paramètres de l’appareil.';

  @override
  String submittedOn(String date) {
    return 'Envoyée le $date';
  }

  @override
  String departureCountdown(int days, int hours) {
    return 'Départ dans $days jours et $hours heures';
  }

  @override
  String requestSentCount(int count) {
    return 'Votre demande pour $count participants a été envoyée à l’agence pour examen manuel.';
  }

  @override
  String requestApprovalSpots(int count) {
    return 'Approuver la demande ($count places)';
  }

  @override
  String reserveSeats(int count, String code) {
    return 'Réserver $count places pour $code ?';
  }

  @override
  String waitQueueSpots(int count) {
    return '$count places · Liste d’attente';
  }

  @override
  String reservationWithStatus(String status) {
    return 'Voir votre réservation $status';
  }

  @override
  String upToTravelers(int count) {
    return 'Jusqu’à $count voyageurs, vous compris. Chaque accompagnant répond aux mêmes questions individuelles.';
  }

  @override
  String tripPriceRange(String minimum, String maximum) {
    return 'Prix des voyages publiés : de $minimum à $maximum DZD';
  }

  @override
  String get uiAlgeria => 'Algérie';

  @override
  String get uiDepartureCity => 'Ville de départ';

  @override
  String get uiDestinationCity => 'Ville de destination';

  @override
  String get uiDepartureLocation => 'Lieu de départ';

  @override
  String get uiDestinationLocation => 'Lieu de destination';

  @override
  String get uiDestinationWilaya2 => 'Wilaya de destination';

  @override
  String get uiOptional => 'Facultatif';

  @override
  String get uiNoPhone => 'Aucun numéro';

  @override
  String get uiQuestion => 'Question';

  @override
  String upToParticipantsPerRequest(int count) {
    return 'Jusqu’à $count participants par demande';
  }

  @override
  String confirmedCapacity(int confirmed, int capacity) {
    return '$confirmed/$capacity confirmés';
  }

  @override
  String participantNumber(int number) {
    return 'Participant $number';
  }

  @override
  String cancelReservedSeats(String code, int count) {
    return 'Annuler $code et libérer $count places réservées ?';
  }

  @override
  String get nextActionPending =>
      'Attendez l’examen de l’agence. Vous pouvez modifier ou retirer cette demande.';

  @override
  String get nextActionWaitlisted =>
      'L’agence vous contactera si une place se libère.';

  @override
  String get nextActionConfirmed =>
      'Votre place est confirmée. Vérifiez les détails du rendez-vous avant le départ.';

  @override
  String get nextActionCancellation =>
      'Votre demande d’annulation attend l’approbation de l’agence.';

  @override
  String get nextActionRejected => 'L’agence a refusé cette demande.';

  @override
  String get nextActionClosed => 'Cette réservation est clôturée.';

  @override
  String get uiUnableVerifySession =>
      'Impossible de vérifier votre session. Vérifiez votre connexion.';

  @override
  String get uiSessionExpired => 'Votre session a expiré.';

  @override
  String get uiSessionRefreshFailed =>
      'Votre session n’a pas pu être actualisée.';

  @override
  String get uiRequestCouldNotBeCompleted =>
      'La demande n’a pas pu être effectuée.';

  @override
  String get uiCancellationRequestSubmitted => 'Demande d’annulation envoyée';

  @override
  String get uiReservationCancelled => 'Réservation annulée';

  @override
  String get uiReservationWaitlisted => 'Réservation sur liste d’attente';

  @override
  String get uiReservationCancellationApproved =>
      'Annulation de la réservation approuvée';

  @override
  String get uiNewReservationRequest => 'Nouvelle demande de réservation';

  @override
  String get statusCancelledByTraveler => 'Annulée par le voyageur';

  @override
  String get statusCancelledByAgency => 'Annulée par l’agence';

  @override
  String notificationTripCancelled(String trip) {
    return 'Le voyage « $trip » a été annulé par l’agence.';
  }

  @override
  String notificationTripCancelledByAgency(String agency, String trip) {
    return '$agency a annulé le voyage « $trip ».';
  }

  @override
  String notificationTravelerRequest(String traveler, String trip) {
    return '$traveler a demandé une place pour $trip.';
  }

  @override
  String notificationTravelerCancellationRequest(String traveler, String trip) {
    return '$traveler a demandé l’annulation de sa réservation pour $trip.';
  }

  @override
  String notificationAgencyConfirmed(String agency, String trip) {
    return '$agency a confirmé votre réservation pour $trip.';
  }

  @override
  String notificationAgencyDeclined(String agency, String trip) {
    return '$agency a refusé votre réservation pour $trip.';
  }

  @override
  String notificationAgencyWaitlisted(String agency, String trip) {
    return '$agency a placé votre réservation pour $trip sur liste d’attente.';
  }

  @override
  String notificationAgencyCancellationApproved(String agency, String trip) {
    return '$agency a approuvé l’annulation de votre réservation pour $trip.';
  }

  @override
  String notificationReason(String reason) {
    return 'Motif : $reason';
  }

  @override
  String notificationCancellationSubmitted(String trip) {
    return 'Une demande d’annulation a été envoyée pour $trip.';
  }

  @override
  String notificationReservationCancelled(String trip) {
    return 'Votre réservation pour $trip a été annulée.';
  }

  @override
  String notificationReservationStatus(String trip, String status) {
    return 'Votre réservation pour $trip est maintenant $status.';
  }

  @override
  String notificationNewRequest(String code, String trip) {
    return '$code a été envoyée pour $trip.';
  }

  @override
  String createAccountType(String type) {
    return 'Créer un compte $type';
  }

  @override
  String get integrationOffline => 'Vous êtes hors ligne';

  @override
  String get integrationSavedInformation =>
      'Affichage des informations enregistrées précédemment.';

  @override
  String get integrationBackendUnavailable =>
      'Safra ne peut pas se connecter pour le moment';

  @override
  String get integrationSynchronizing =>
      'Synchronisation de vos informations...';

  @override
  String get integrationCacheEmpty =>
      'Ces informations ne sont pas encore enregistrées sur votre appareil. Connectez-vous à Internet pour les charger.';

  @override
  String get integrationCacheMiss =>
      'Ces informations ne sont pas enregistrées sur cet appareil. Connectez-vous à Internet pour les charger.';

  @override
  String get integrationBackOnlineUpdated =>
      'Vous êtes de nouveau en ligne. Informations mises à jour.';

  @override
  String get integrationBackOnline => 'Vous êtes de nouveau en ligne.';

  @override
  String get integrationOfflineAction =>
      'Connectez-vous à Internet pour effectuer cette action.';

  @override
  String get integrationAttachmentOffline =>
      'Connectez-vous à Internet pour ouvrir ou télécharger cette pièce jointe.';

  @override
  String get integrationNoPreview =>
      'Aucun aperçu n\'est disponible pour ce type de fichier. Utilisez Télécharger.';

  @override
  String get integrationNoOpenApp =>
      'Aucune application ne peut ouvrir ce fichier. Utilisez Télécharger.';

  @override
  String get integrationTapToOpen => 'Appuyez pour ouvrir';

  @override
  String get integrationDownloadAttachment => 'Télécharger la pièce jointe';

  @override
  String get integrationAttachmentForbidden =>
      'Vous n\'avez pas accès à cette pièce jointe.';

  @override
  String get integrationAttachmentMissing =>
      'Cette pièce jointe n\'est plus disponible.';

  @override
  String get integrationAttachmentError =>
      'Impossible d\'ouvrir la pièce jointe. Vérifiez votre connexion et réessayez.';

  @override
  String get integrationPublishChanges =>
      'Publiez les modifications pour mettre à jour les questions des nouvelles réservations.';

  @override
  String get integrationSaveDraft => 'Enregistrer le brouillon';

  @override
  String get integrationAgencyProfileOptional =>
      'Profil de l\'agence (facultatif)';

  @override
  String get integrationAgencyDescription => 'Description de l\'agence';

  @override
  String get integrationPhoneExample => 'Exemple : +213555123456';

  @override
  String get integrationSavedTripWarning =>
      'Détails du voyage enregistrés. Les places et les prix ont peut-être changé. Connectez-vous avant de demander une place.';

  @override
  String get integrationMarkReadOffline =>
      'Connectez-vous à Internet pour marquer les notifications comme lues.';

  @override
  String get integrationVerifySessionOffline =>
      'Connectez-vous à Internet pour vérifier votre session ou vous identifier.';

  @override
  String get integrationImageDisplayError =>
      'Impossible d\'afficher cette image.';

  @override
  String get integrationPushRegistrationPending =>
      'Configuration des notifications en cours. Safra réessaiera automatiquement.';

  @override
  String integrationLastSynced(String day, String time) {
    return 'Dernière synchronisation : $day à $time';
  }

  @override
  String get integrationToday => 'aujourd\'hui';

  @override
  String integrationSavedTripCount(int count) {
    return '$count voyages enregistrés';
  }

  @override
  String get registrationVerifyTitle => 'Vérifiez votre adresse e-mail';

  @override
  String get registrationVerifySubtitle =>
      'Saisissez le code à six chiffres pour finaliser la création de votre compte Safra.';

  @override
  String get registrationOtpLabel => 'Code de vérification à six chiffres';

  @override
  String get registrationVerifyAction => 'Vérifier mon adresse';

  @override
  String get registrationVerifying => 'Vérification…';

  @override
  String get registrationSending => 'Demande de code…';

  @override
  String get registrationChecking => 'Vérification de votre inscription…';

  @override
  String get registrationResend => 'Renvoyer le code';

  @override
  String get registrationSend => 'Envoyer le code';

  @override
  String registrationCountdown(int seconds) {
    return 'Renvoyer dans $seconds s';
  }

  @override
  String get registrationChangeEmail => 'Modifier l’adresse e-mail';

  @override
  String get registrationRestart => 'Recommencer l’inscription';

  @override
  String get registrationRefresh => 'Vérifier l’état de l’inscription';

  @override
  String get registrationAccepted =>
      'Cherchez le code dans votre boîte de réception et vos indésirables.';

  @override
  String get registrationPending =>
      'Votre demande d’envoi est en cours. Vérifiez son état ou demandez un nouveau code dès que possible.';

  @override
  String get registrationDeliveryFailed =>
      'Le code n’a pas pu être envoyé. Demandez-en un nouveau dès que possible.';

  @override
  String get registrationDeliveryUncertain =>
      'L’envoi du message reste incertain. Utilisez le code s’il arrive ou demandez-en un nouveau dès que possible.';

  @override
  String get registrationChallengeMissing =>
      'Demandez un code pour continuer cette inscription.';

  @override
  String get registrationOffline =>
      'Connectez-vous à Internet pour vérifier ou demander un code.';

  @override
  String get registrationUnavailable =>
      'L’inscription est temporairement indisponible. Réessayez.';

  @override
  String get registrationStorageIssue =>
      'Gardez cet écran ouvert. Safra n’a pas pu enregistrer votre progression sur cet appareil.';

  @override
  String get registrationInvalidCode =>
      'Ce code est incorrect ou a expiré. Consultez votre dernier e-mail.';

  @override
  String get registrationNotFound =>
      'Cette inscription est indisponible. Recommencez l’inscription.';

  @override
  String get registrationChallengeChanged =>
      'Le code de vérification a changé. Consultez votre dernier e-mail.';

  @override
  String get registrationExpired =>
      'Cette inscription a expiré. Recommencez pour demander un nouveau code.';

  @override
  String get registrationCancelled => 'Cette inscription a été annulée.';

  @override
  String get registrationCompleted =>
      'Votre compte est prêt. Connectez-vous pour continuer.';

  @override
  String get registrationVerified => 'Adresse e-mail vérifiée';

  @override
  String get registrationDuplicate =>
      'Un compte utilise déjà ces coordonnées. Connectez-vous ou vérifiez les informations saisies.';

  @override
  String get registrationInvalidEmail =>
      'Saisissez une adresse e-mail valide pour continuer.';

  @override
  String get registrationInvalidFields =>
      'Vérifiez les informations d’inscription et réessayez.';

  @override
  String get registrationConfirmRequired =>
      'Saisissez de nouveau votre mot de passe';

  @override
  String get registrationBirthDateInvalid =>
      'Choisissez une date de naissance valide au plus tard aujourd’hui';

  @override
  String get registrationTravelerMinimumAge =>
      'Vous devez avoir au moins 12 ans pour créer un compte.';

  @override
  String get registrationAgencyNameTooLong =>
      'Limitez le nom de l’agence à 180 caractères';

  @override
  String get registrationCityTooLong =>
      'Limitez le nom de la ville à 120 caractères';

  @override
  String get registrationFieldInvalid => 'Vérifiez la valeur saisie';

  @override
  String get registrationAccountInactive => 'Ce compte n’est pas actif.';

  @override
  String get registrationWilayaUnselected => 'Aucune wilaya sélectionnée';

  @override
  String get registrationRateLimited =>
      'Trop de demandes. Patientez avant de réessayer.';

  @override
  String get registrationCooldown =>
      'Attendez la fin du compte à rebours avant de demander un autre code.';

  @override
  String get registrationExhausted =>
      'Vous avez utilisé toutes vos tentatives. Recommencez l’inscription.';

  @override
  String get registrationSignIn => 'Se connecter';

  @override
  String get uiContinueWithGoogle => 'Continuer avec Google';

  @override
  String get uiContinueWithEmail => 'Continuer avec une adresse e-mail';

  @override
  String get uiCreateAnAccountWithEmail =>
      'Créer un compte avec une adresse e-mail';

  @override
  String get uiSignInWithEmail => 'Se connecter avec une adresse e-mail';

  @override
  String get uiChooseHowToContinue => 'Choisissez comment continuer.';

  @override
  String get uiGoogleSignInCouldNotBeCompleted =>
      'La connexion avec Google a échoué.';

  @override
  String get uiSignInWithYourSafraPasswordToLinkGoogle =>
      'Connectez-vous avec votre mot de passe Safra pour associer Google.';

  @override
  String get uiGoogleSignInExpired =>
      'La connexion avec Google a expiré. Réessayez.';

  @override
  String get uiVerifiedGoogleRequired =>
      'Un compte Google vérifié est nécessaire.';

  @override
  String get uiGoogleUnavailable =>
      'La connexion avec Google est temporairement indisponible.';

  @override
  String get uiGoogleAccountMismatch =>
      'Ce compte Google ne correspond pas à votre compte Safra.';

  @override
  String get uiGoogleEmailMismatch =>
      'Utilisez le compte Google avec la même adresse e-mail.';

  @override
  String get uiGoogleLinkConflict =>
      'Ce compte Google est associé à un autre compte Safra.';

  @override
  String get uiGoogleLinkFailed => 'L\'association du compte Google a échoué.';

  @override
  String get uiGoogleLinkUnavailable =>
      'Cette adresse e-mail appartient déjà à un compte Safra sans mot de passe. Contactez l\'assistance pour le récupérer.';

  @override
  String get uiGoogleAlreadyRegistered => 'Ce compte Google est déjà inscrit.';

  @override
  String get uiChooseGoogleAgain =>
      'Sélectionnez à nouveau votre compte Google.';

  @override
  String get googleMailboxVerificationRequired =>
      'V?rifiez d?abord cette adresse avec un code Safra. Connectez-vous ensuite avec Google et saisissez votre mot de passe Safra pour l?associer.';

  @override
  String get qrPassTitle => 'Billets du voyage';

  @override
  String get qrPassOpen => 'Voir les billets du voyage';

  @override
  String get qrPassHint =>
      'Présentez le billet de chaque personne à l\'enregistrement.';

  @override
  String get qrPassSuspended =>
      'Les billets sont suspendus pendant la demande d\'annulation.';

  @override
  String get qrPassExpired => 'Ces billets ont expiré à la fin du voyage.';

  @override
  String get qrPassInactive =>
      'Les billets ne sont pas disponibles pour cette réservation ou ce voyage.';

  @override
  String get qrPassSave => 'Enregistrer dans la galerie';

  @override
  String get qrPassShare => 'Partager le billet';

  @override
  String get qrPassSaveShort => 'Enregistrer';

  @override
  String get qrPassShareShort => 'Partager';

  @override
  String get qrPassSaved => 'Billet enregistré dans votre galerie.';

  @override
  String get qrPassSaveFailed =>
      'Impossible d\'enregistrer ce billet. Vérifiez l\'accès aux photos et réessayez.';

  @override
  String get qrPassShareFailed =>
      'Impossible de partager ce billet. Réessayez.';

  @override
  String get qrPassLoadFailed =>
      'Impossible de charger les billets du voyage. Réessayez.';

  @override
  String get qrPassServerUnavailable =>
      'Les billets du voyage ne sont pas encore disponibles. Vous pouvez consulter les détails du voyage.';

  @override
  String get qrPassAnnouncementsFailed =>
      'Impossible d\'ouvrir les annonces du voyage. Réessayez.';

  @override
  String get qrPassNoCode => 'Aucun code QR n\'est disponible pour ce billet.';

  @override
  String get detailMeetingPoint => 'Point de rendez-vous';

  @override
  String get detailPricePerTraveler => 'Prix par voyageur';

  @override
  String get checkinTitle => 'Enregistrement du voyage';

  @override
  String get checkinLoadFailed =>
      'Chargement impossible. Vérifiez votre connexion et réessayez.';

  @override
  String get checkinActionFailed =>
      'Impossible de modifier la présence. Réessayez.';

  @override
  String get checkinKeep => 'Garder';

  @override
  String get checkinConfirm => 'Confirmer';

  @override
  String get checkinReopen => 'Rouvrir l’enregistrement';

  @override
  String get checkinStart => 'Démarrer l’enregistrement';

  @override
  String get checkinScan => 'Scanner un billet';

  @override
  String get checkinEndConfirm =>
      'Terminer maintenant ? Vous pourrez rouvrir avant la fin du voyage.';

  @override
  String get checkinEnd => 'Terminer l’enregistrement';

  @override
  String get checkinRoster => 'Présence des voyageurs';

  @override
  String get checkinSearch => 'Rechercher un voyageur';

  @override
  String get checkinAll => 'Tous';

  @override
  String get checkinPresent => 'Présent';

  @override
  String get checkinAbsent => 'Non enregistré';

  @override
  String get checkinEmpty => 'Aucun voyageur trouvé.';

  @override
  String get checkinPrevious => 'Précédent';

  @override
  String get checkinNext => 'Suivant';

  @override
  String get checkinUndo => 'Annuler l’enregistrement';

  @override
  String get checkinMark => 'Marquer présent';

  @override
  String get checkinUndoConfirm => 'Annuler la présence de cette personne ?';

  @override
  String get checkinOpen => 'Enregistrement ouvert';

  @override
  String get checkinEnded => 'Enregistrement terminé';

  @override
  String get checkinNotStarted => 'Enregistrement non commencé';

  @override
  String get checkinCancelled => 'Voyage annulé';

  @override
  String get checkinExpired => 'Voyage terminé';

  @override
  String checkinScanSuccess(String name) {
    return '$name est enregistré';
  }

  @override
  String checkinAlreadyPresent(String name) {
    return '$name est déjà enregistré';
  }

  @override
  String get checkinInvalid =>
      'Ce billet est invalide ou ne correspond pas à ce voyage.';

  @override
  String get checkinClosed => 'Enregistrement fermé. Revenez au voyage.';

  @override
  String get checkinNetworkError =>
      'Impossible de vérifier le billet. Vérifiez votre connexion.';

  @override
  String get checkinTorch => 'Activer la lampe';

  @override
  String get checkinSwitchCamera => 'Changer de caméra';

  @override
  String get checkinCameraError =>
      'Caméra indisponible. Autorisez son accès ou enregistrez manuellement depuis la liste.';

  @override
  String get checkinAim => 'Placez le code QR du billet dans le cadre.';

  @override
  String get checkinNextScan => 'Scanner le suivant';

  @override
  String get checkinTicketStatus => 'Enregistré';

  @override
  String get checkinStartHint =>
      'Commencez quand votre équipe est prête, même avant le départ.';

  @override
  String get checkinEndedHint =>
      'La présence est en pause. Vous pouvez rouvrir avant la fin du voyage.';

  @override
  String get checkinPrimary => 'Voyageur principal';

  @override
  String checkinCompanion(int order) {
    return 'Accompagnant $order';
  }

  @override
  String get checkinUseRoster => 'Utiliser la liste de présence';

  @override
  String get idScanTitle => 'Scanner la carte d’identité';

  @override
  String get idScanFront => 'Scannez le recto de votre carte';

  @override
  String get idScanBack => 'Scannez maintenant le verso';

  @override
  String get idScanGuide =>
      'Placez toute la carte dans le cadre, évitez les reflets et tenez le téléphone immobile.';

  @override
  String get idScanLightOn => 'Allumer la lampe de l’appareil photo';

  @override
  String get idScanLightOff => 'Éteindre la lampe de l’appareil photo';

  @override
  String get idScanLightUnavailable =>
      'La lampe de l’appareil photo n’est pas disponible sur cet appareil.';

  @override
  String get idScanOpeningCamera => 'Ouverture de la caméra…';

  @override
  String get idScanCameraUnavailable =>
      'Caméra indisponible. Autorisez son accès dans les réglages et réessayez.';

  @override
  String get idScanReading => 'Lecture de la carte sur cet appareil…';

  @override
  String get idScanCapture => 'Photographier la carte';

  @override
  String get idScanRescan => 'Scanner à nouveau';

  @override
  String get idScanStartOver => 'Recommencer';

  @override
  String get idScanWrongDocument =>
      'Ce document ne semble pas être une carte d’identité algérienne. Scannez les deux faces à nouveau.';

  @override
  String get idScanExpired =>
      'Cette carte d’identité est expirée. Une carte valide est nécessaire.';

  @override
  String get idScanInvalidDate =>
      'La date de naissance n’a pas pu être vérifiée. Scannez la carte à nouveau.';

  @override
  String get idScanUnreadable =>
      'Certaines informations sont illisibles. Améliorez l’éclairage et scannez les deux faces à nouveau.';

  @override
  String get idScanRegister => 'Scanner votre carte d’identité';

  @override
  String get idScanOwner => 'Scanner la carte du responsable';

  @override
  String get idScanPrivacy =>
      'Les photos restent sur cet appareil et sont supprimées après la lecture.';

  @override
  String get idScanNames => 'Nom lu sur la carte';

  @override
  String get idScanRequired =>
      'Scannez votre carte d’identité avant de créer votre compte.';

  @override
  String get idScanContinue => 'Continuer vers les informations du responsable';

  @override
  String get idScanBackToAgency => 'Retour aux informations de l’agence';

  @override
  String get agencyVerificationTitle => 'Faire vérifier votre agence';

  @override
  String get agencyOwnerDetails => 'Responsable de l’agence';

  @override
  String get agencyVerificationVerified => 'Votre agence est vérifiée.';

  @override
  String get agencyVerificationPending =>
      'Vos documents sont en cours d’examen. Ce statut sera mis à jour après vérification.';

  @override
  String get agencyVerificationRejected =>
      'Vos documents doivent être corrigés. Ajoutez de nouveaux documents pour demander un autre examen.';

  @override
  String get agencyVerificationUnverified =>
      'Vous pouvez publier des voyages, mais les voyageurs verront que votre agence n’est pas vérifiée.';

  @override
  String get agencyVerificationDocumentType => 'Type de document';

  @override
  String get agencyVerificationBusinessRegistration => 'Registre du commerce';

  @override
  String get agencyVerificationOperatingLicense => 'Autorisation d’exercer';

  @override
  String get agencyVerificationOther => 'Autre justificatif';

  @override
  String get agencyVerificationAddDocument => 'Ajouter un document';

  @override
  String get agencyVerificationDontRemind => 'Ne plus me le rappeler';

  @override
  String get agencyVerificationRemoveDocument => 'Retirer le document';

  @override
  String get agencyVerificationSubmit => 'Envoyer pour vérification';

  @override
  String get agencyVerificationFileInvalid =>
      'Choisissez un PDF ou une image de 10 Mo maximum.';

  @override
  String get agencyVerificationUploadFailed =>
      'Échec de l’envoi du document. Vérifiez votre connexion et réessayez.';

  @override
  String get agencyVerificationSubmitFailed =>
      'Impossible d’envoyer vos documents. Réessayez.';

  @override
  String get agencyVerificationDocumentInvalid =>
      'Ce document n’est plus disponible. Retirez-le et importez-le à nouveau.';

  @override
  String get registrationAccountTypeTitle => 'Choisissez un type de compte';

  @override
  String get registrationTravelerDetails => 'Informations du voyageur';

  @override
  String get registrationAgencyDetails => 'Informations de l’agence';

  @override
  String get registrationAgencyOwner => 'Responsable de l’agence';

  @override
  String get idScanSectionTitle => 'Carte d’identité';

  @override
  String get idScanAction => 'Scanner la carte';

  @override
  String get memoriesTitle => 'Souvenirs du voyage';

  @override
  String get memoriesAgencySubtitle =>
      'Partagez les moments de votre voyage terminé.';

  @override
  String get memoriesTravelerSubtitle =>
      'Photos partagées par l\'organisateur du voyage.';

  @override
  String get memoriesAgencyAction => 'Partager les souvenirs';

  @override
  String get memoriesAgencyHint =>
      'Collez le lien d\'un dossier Google Drive. Les photos restent sur Drive.';

  @override
  String get memoriesFolderLink => 'Lien du dossier Google Drive';

  @override
  String get memoriesMessage => 'Un mot pour les voyageurs (facultatif)';

  @override
  String get memoriesPublish => 'Partager les souvenirs';

  @override
  String get memoriesCheckLink => 'Vérifier l\'accès au dossier';

  @override
  String get memoriesClearLink => 'Effacer le lien';

  @override
  String get memoriesCheckError => 'Impossible de vérifier ce lien de dossier.';

  @override
  String get memoriesSharingTip =>
      'Pour faciliter l\'accès, réglez le dossier Drive sur Tous les utilisateurs disposant du lien · Lecteur. Un dossier privé est autorisé, mais les voyageurs peuvent avoir besoin d\'une autorisation.';

  @override
  String get memoriesSave => 'Enregistrer les modifications';

  @override
  String get memoriesRemove => 'Retirer les souvenirs partagés';

  @override
  String get memoriesRemoveConfirm =>
      'Retirer ce lien de Safra ? Les voyageurs ne le trouveront plus ici.';

  @override
  String get memoriesOpenDrive => 'Ouvrir dans Google Drive';

  @override
  String get memoriesViewPhotos => 'Voir les photos';

  @override
  String get memoriesRestricted =>
      'Ce dossier peut nécessiter un accès Google. Accordez l\'accès Lecteur aux voyageurs ou choisissez Tous les utilisateurs disposant du lien.';

  @override
  String get memoriesPublic => 'Ce dossier est accessible avec son lien.';

  @override
  String get memoriesUnchecked =>
      'Nous n\'avons pas pu vérifier l\'accès au dossier. Vérifiez le lien avant de le partager.';

  @override
  String get memoriesNoPhotos =>
      'Aucune photo n\'est encore disponible dans la galerie. Vous pouvez ouvrir le dossier dans Drive.';

  @override
  String get memoriesUnavailable =>
      'Les souvenirs du voyage n\'ont pas encore été partagés.';

  @override
  String get memoriesLoadError =>
      'Impossible de charger les souvenirs. Vérifiez votre connexion et réessayez.';

  @override
  String get memoriesSaveError =>
      'Impossible d\'enregistrer les souvenirs. Vérifiez le lien et réessayez.';

  @override
  String get memoriesSaved => 'Les souvenirs sont prêts pour les voyageurs.';

  @override
  String get memoriesRemoved => 'Les souvenirs du voyage ont été retirés.';

  @override
  String get memoriesPhotoError =>
      'Impossible de charger les photos. Ouvrez plutôt le dossier dans Drive.';

  @override
  String get memoriesSavePhoto => 'Enregistrer la photo';

  @override
  String get memoriesPhotoSaved => 'Photo enregistrée dans la galerie.';

  @override
  String get memoriesPhotoSaveFailed =>
      'Impossible d\'enregistrer cette photo. Réessayez.';

  @override
  String get memoriesOriginalLoadFailed =>
      'Impossible de charger la photo en haute qualité. Ouvrez-la dans Drive.';

  @override
  String get memoriesGalleryUnavailable =>
      'Ouvrez le dossier dans Drive pour voir les photos.';

  @override
  String get memoriesOpenError =>
      'Impossible d\'ouvrir Google Drive sur cet appareil.';

  @override
  String get memoriesMore => 'Charger plus de photos';

  @override
  String get memoriesAfterTrip => 'Disponible après la fin du voyage';

  @override
  String get memoriesInvalidLink =>
      'Collez un lien valide vers un dossier Google Drive, pas vers un fichier.';

  @override
  String get memoriesTripUnavailable =>
      'Ce voyage est introuvable pour votre agence.';

  @override
  String get memoriesServerUnavailable =>
      'Les souvenirs ne sont pas encore disponibles sur le serveur. Mettez à jour ou redémarrez le backend.';

  @override
  String memoriesNotificationBody(String agencyName, String tripTitle) {
    return '$agencyName a partagé les photos du voyage $tripTitle.';
  }

  @override
  String get billingTitle => 'Safra Pro';

  @override
  String get billingSubtitle =>
      'Choisissez la durée de l\'offre Pro pour votre agence.';

  @override
  String get billingTestMode => 'Paiement d\'essai';

  @override
  String get billingManualRenewal =>
      'Le renouvellement est manuel. Si vous payez maintenant, le mois ou l\'année choisi s\'ajoute à la fin de votre période Pro actuelle.';

  @override
  String get billingCurrentPlan => 'Offre actuelle';

  @override
  String get billingSimple => 'Simple';

  @override
  String get billingPro => 'Pro';

  @override
  String billingExpires(String date) {
    return 'Active jusqu\'au $date';
  }

  @override
  String get billingChoosePeriod => 'Choisissez une durée';

  @override
  String get billingMonthly => 'Mensuelle';

  @override
  String get billingYearly => 'Annuelle';

  @override
  String get billingOneMonth =>
      'Un mois de Pro à partir du paiement ou de la fin de la période actuelle.';

  @override
  String get billingOneYear =>
      'Un an de Pro à partir du paiement ou de la fin de la période actuelle.';

  @override
  String get billingPending =>
      'Un paiement est en attente. Terminez-le dans le navigateur ; votre forfait sera mis à jour à votre retour.';

  @override
  String get billingNotReady =>
      'Le tarif d\'essai ou la clé de paiement n\'est pas encore configuré.';

  @override
  String get billingUpgrade => 'Passer à Pro';

  @override
  String get billingExtend => 'Renouveler Pro';

  @override
  String get billingManage => 'Voir les offres Pro';

  @override
  String get billingOpening => 'Ouverture du paiement…';

  @override
  String get billingSecureCheckout =>
      'Le paiement se fait sur la page sécurisée de Chargily Pay.';

  @override
  String get billingReturnHint =>
      'Après le paiement, revenez ici pour voir votre statut Pro.';

  @override
  String get billingCheckoutError =>
      'Impossible d\'ouvrir la page de paiement. Réessayez.';

  @override
  String get billingStatusError =>
      'Impossible de charger votre offre. Réessayez.';

  @override
  String get billingExpiredNotificationTitle =>
      'Votre période Safra Pro est terminée';

  @override
  String get billingExpiredNotificationBody =>
      'Votre période Pro est terminée. Votre agence utilise maintenant l\'offre Simple.';

  @override
  String get guestExploreTrips => 'Explorer les voyages';

  @override
  String get guestBrowseHint => 'Vous explorez sans compte';

  @override
  String get guestSignIn => 'Se connecter';

  @override
  String get guestCreateAccount => 'Créer un compte';

  @override
  String get guestJoinTitle => 'Envie de participer à ce voyage ?';

  @override
  String get guestJoinDescription =>
      'Connectez-vous ou créez un compte pour demander votre place.';

  @override
  String get guestTripUnavailable =>
      'Ce voyage n\'est plus disponible. Explorez les autres voyages.';

  @override
  String get contactCall => 'Appeler';

  @override
  String get contactWhatsApp => 'WhatsApp';

  @override
  String get contactOpenFailed =>
      'Impossible d\'ouvrir une application d\'appel ou de messagerie.';

  @override
  String get registrationAge => 'Âge';

  @override
  String get publicAgencyTitle => 'Profil de l?agence';

  @override
  String get publicAgencyAbout => '? propos de l?agence';

  @override
  String get publicAgencyPreviousTrips => 'Voyages pr?c?dents';

  @override
  String get publicAgencyNoPreviousTrips =>
      'Aucun voyage termin? ? afficher pour le moment.';

  @override
  String get publicAgencySocial => 'Retrouvez-nous en ligne';

  @override
  String get publicAgencyWebsite => 'Site web';

  @override
  String get publicAgencyFacebookUrl => 'Lien du profil Facebook';

  @override
  String get publicAgencyInstagramUrl => 'Lien du profil Instagram';

  @override
  String get publicAgencyInvalidSocialUrl =>
      'Saisissez un lien HTTPS valide vers cette plateforme.';

  @override
  String get publicAgencyLoadMore => 'Voir plus de voyages';

  @override
  String get publicAgencyUnavailable =>
      'Impossible de charger le profil de cette agence.';

  @override
  String get publicAgencyOpenFailed => 'Impossible d?ouvrir ce lien.';

  @override
  String get publicAgencyViewProfile => 'Voir le profil de l?agence';

  @override
  String get publicAgencyCurrentTrips => 'Voyages disponibles';

  @override
  String get publicAgencyNoCurrentTrips =>
      'Aucun autre voyage disponible pour le moment.';

  @override
  String get publicAgencyDeparture => 'D?part';

  @override
  String get publicAgencyDestination => 'Destination';

  @override
  String get publicAgencyDate => 'Date';

  @override
  String get publicAgencyPricePerTraveler => 'Prix par voyageur';

  @override
  String get publicAgencyPlaces => 'places';

  @override
  String get publicAgencyViewTrip => 'Voir le voyage';

  @override
  String get guideOpenFailed =>
      'Impossible d’ouvrir le guide Safra. Vérifiez qu’un navigateur est disponible.';

  @override
  String get tripHistoryTitle => 'Voyages précédents';

  @override
  String get tripHistoryProfileHint => 'Vos voyages et souvenirs partagés';

  @override
  String get tripHistoryIntro =>
      'Retrouvez les voyages auxquels vous avez participé.';

  @override
  String get tripHistoryLoadError =>
      'Impossible de charger vos voyages précédents. Vérifiez votre connexion et réessayez.';

  @override
  String get tripHistoryEmptyTitle => 'Votre aventure commence';

  @override
  String get tripHistoryEmptyBody =>
      'Les voyages auxquels vous participez apparaîtront ici une fois terminés.';

  @override
  String get tripHistoryLoadMore => 'Voir plus de voyages';

  @override
  String get tripHistoryLoadingMore => 'Chargement des voyages…';

  @override
  String get pressBackAgainToExit =>
      'Appuyez encore sur Retour pour quitter Safra';

  @override
  String get agencyReportAction => 'Signaler cette agence';

  @override
  String get agencyReportTitle => 'Signalement';

  @override
  String get agencyReportIntro =>
      'Signalez à l’équipe Safra un problème concernant cette agence.';

  @override
  String get agencyReportCategory => 'Quel est le problème ?';

  @override
  String get agencyReportSafety => 'Problème de sécurité';

  @override
  String get agencyReportMisleading => 'Informations trompeuses';

  @override
  String get agencyReportPayment => 'Paiement ou remboursement';

  @override
  String get agencyReportConduct => 'Comportement de l’agence';

  @override
  String get agencyReportOther => 'Autre problème';

  @override
  String get agencyReportChooseCategory => 'Choisissez une catégorie.';

  @override
  String get agencyReportDescription => 'Décrivez ce qui s’est passé';

  @override
  String get agencyReportHint =>
      'Précisez, par exemple, le nom du voyage, la date et les faits.';

  @override
  String get agencyReportDescriptionShort =>
      'Veuillez saisir au moins 20 caractères.';

  @override
  String get agencyReportPrivacy =>
      'Votre signalement et les informations de votre compte sont transmis à l’équipe Safra pour examen. N’incluez aucun mot de passe, numéro de carte bancaire ou numéro de pièce d’identité.';

  @override
  String get agencyReportSubmit => 'Envoyer le signalement';

  @override
  String get agencyReportSending => 'Envoi en cours…';

  @override
  String get agencyReportSentTitle => 'Signalement reçu';

  @override
  String get agencyReportSentBody =>
      'Merci de nous avoir informés. L’équipe Safra examinera votre signalement. Il ne sera pas publié sur le profil de l’agence.';

  @override
  String get agencyReportDone => 'Retour à l’agence';

  @override
  String get agencyReportRetry => 'Réessayer';

  @override
  String get agencyReportFailed =>
      'Impossible d’envoyer votre signalement. Votre texte est conservé sur cette page. Vérifiez votre connexion et réessayez.';

  @override
  String get agencyReportRateLimit =>
      'Vous avez atteint la limite de signalements pour aujourd’hui. Réessayez plus tard.';

  @override
  String get agencyReportOffline =>
      'Connectez-vous à Internet pour envoyer votre signalement.';

  @override
  String get reminderSettingsTitle => 'Rappels et conseils';

  @override
  String get reminderPageTitle => 'Rappels';

  @override
  String get reminderPreviewPageTitle => 'Aperçus';

  @override
  String get reminderSettingsIntro =>
      'Choisissez comment Safra vous aide à découvrir ses fonctionnalités.';

  @override
  String get reminderTipsLabel => 'Conseils et rappels de voyage';

  @override
  String get reminderTipsDescription =>
      'Des suggestions occasionnelles dans Safra et des rappels de voyage par notification si les notifications de l’appareil sont activées.';

  @override
  String get reminderOffersLabel => 'Offres Pro';

  @override
  String get reminderOffersDescription =>
      'Des présentations occasionnelles des formules Safra Pro dans l’application.';

  @override
  String get reminderDiscoveryLabel => 'Suggestions de voyages';

  @override
  String get reminderDiscoveryDescription =>
      'Une suggestion si votre compte existe depuis au moins 50 jours sans réservation. Les notifications push doivent aussi être activées.';

  @override
  String get reminderOperationalNotice =>
      'Ces choix ne désactivent pas les décisions de réservation, les annonces des agences ni les autres alertes du compte. Vous pouvez masquer définitivement un conseil depuis son message.';

  @override
  String get reminderSettingsFailed =>
      'Impossible de charger ou d’enregistrer vos préférences. Vérifiez votre connexion et réessayez.';

  @override
  String get reminderPreviewTitle => 'Aperçu des rappels';

  @override
  String get reminderPreviewIntro =>
      'Ces aperçus de débogage utilisent le même design que les vrais rappels. Choisissez un message pour l’afficher immédiatement. Aucun historique n’est modifié et les boutons ne lancent aucune action réelle.';

  @override
  String get reminderPreviewNotice =>
      'Aperçu de test uniquement. Les boutons le ferment sans modifier vos voyages, vos préférences ni les limites des rappels.';

  @override
  String get reminderTestBadge => 'APERÇU DE TEST';

  @override
  String get reminderSafraTip => 'UN CONSEIL SAFRA';

  @override
  String get reminderClose => 'Fermer';

  @override
  String get reminderLater => 'Me rappeler plus tard';

  @override
  String get reminderNeverAgain => 'Ne plus afficher';

  @override
  String get reminderRetry => 'Réessayer';

  @override
  String get reminderDiscoveryTitle => 'Votre prochaine escapade vous attend';

  @override
  String get reminderDiscoveryBody =>
      'Découvrez les prochains voyages des agences et trouvez celui qui vous correspond.';

  @override
  String get pricingTitle => 'Prix du voyage';

  @override
  String get pricingEntry => 'Calculez le prix de votre voyage';

  @override
  String get pricingEntryHint =>
      'Équilibrez coûts, places et bénéfice avant de publier.';

  @override
  String get pricingIntro => 'Un budget clair, un prix réfléchi.';

  @override
  String get pricingIntroHint =>
      'Ajustez vos chiffres pour estimer la rentabilité du voyage.';

  @override
  String get pricingSuggested => 'Prix conseillé / voyageur';

  @override
  String get pricingTarget => 'Bénéfice total souhaité';

  @override
  String get pricingTravelers => 'Voyageurs payants';

  @override
  String get pricingCapacity => 'Capacité totale';

  @override
  String get pricingTravelersHint =>
      'Basez le budget sur une fréquentation réaliste, pas seulement sur un voyage complet.';

  @override
  String get pricingCosts => 'Coûts du voyage';

  @override
  String get pricingAddCost => 'Ajouter un coût';

  @override
  String get pricingEditCost => 'Modifier le coût';

  @override
  String get pricingCostName => 'Intitulé du coût';

  @override
  String get pricingFixed => 'Coût fixe';

  @override
  String get pricingPerTraveler => 'Par voyageur';

  @override
  String get pricingBasisHint =>
      'Les coûts fixes sont payés pour le voyage. Les coûts par voyageur augmentent avec le nombre de voyageurs payants.';

  @override
  String get pricingUnitCost => 'Coût unitaire (DZD)';

  @override
  String get pricingQuantity => 'Quantité';

  @override
  String get pricingSaveCost => 'Enregistrer';

  @override
  String get pricingCancel => 'Annuler';

  @override
  String get pricingRemove => 'Supprimer ce coût';

  @override
  String get pricingBus => 'Transport';

  @override
  String get pricingMeals => 'Repas';

  @override
  String get pricingBudget => 'Vos hypothèses';

  @override
  String get pricingAdvanced => 'Réserve, frais et arrondi';

  @override
  String get pricingContingency => 'Réserve sur les coûts (%)';

  @override
  String get pricingContingencyHint => 'Une marge pour les dépenses imprévues.';

  @override
  String get pricingFee => 'Frais sur le chiffre d’affaires (%)';

  @override
  String get pricingFeeHint =>
      'Indiquez uniquement les frais réellement payés. Il ne s’agit pas de frais Safra.';

  @override
  String get pricingRound => 'Arrondir au multiple supérieur (DZD)';

  @override
  String get pricingWhatIf => 'Testez votre prix de vente';

  @override
  String get pricingSellingPrice => 'Prix de vente / voyageur (DZD)';

  @override
  String get pricingUseSuggested => 'Utiliser le prix conseillé';

  @override
  String get pricingRevenue => 'Chiffre d’affaires';

  @override
  String get pricingTotalCost => 'Coûts totaux';

  @override
  String get pricingProfit => 'Bénéfice estimé';

  @override
  String get pricingBreakEven => 'Voyageurs pour couvrir les coûts';

  @override
  String get pricingTargetCount => 'Voyageurs pour le bénéfice visé';

  @override
  String get pricingNotReachable => 'Non atteignable';

  @override
  String get pricingScenarioTitle => 'Et si le voyage ne se remplit pas ?';

  @override
  String get pricingScenarioHint =>
      'Même prix de vente, fréquentation différente. Le dernier montant indique le prix nécessaire pour atteindre le bénéfice souhaité avec cet effectif.';

  @override
  String get pricingNeededPrice => 'Prix pour le bénéfice visé';

  @override
  String get pricingLossWarning =>
      'Ce prix entraîne une perte avec la fréquentation prévue. Augmentez le prix ou réduisez les coûts.';

  @override
  String get pricingUnreachableWarning =>
      'Même complet, le voyage ne couvre pas ses coûts à ce prix. Revoyez les coûts par voyageur, les frais ou le prix de vente.';

  @override
  String get pricingTargetWarning =>
      'Le bénéfice prévu reste inférieur à l’objectif. Le prix conseillé indique le montant nécessaire avec cet effectif.';

  @override
  String get pricingDisclosure =>
      'Une estimation fondée sur vos coûts, sans garantie de demande ni de bénéfice. Intégrez personnel, places gratuites, taxes et remises dans vos coûts. Les budgets ne sont pas enregistrés et sont effacés en quittant cette page.';

  @override
  String get pricingFixedTotal => 'Total des coûts fixes';

  @override
  String get pricingVariableTotal => 'Coûts variables / voyageur';

  @override
  String get pricingReserveTotal => 'Réserve pour imprévus';

  @override
  String get pricingFeeTotal => 'Frais sur les recettes';

  @override
  String get pricingInvalid =>
      'Vérifiez vos effectifs et montants, y compris la réserve et les frais.';

  @override
  String get pricingNumberError =>
      'Saisissez un montant valide (2 décimales maximum).';

  @override
  String get pricingWholeError =>
      'Saisissez un entier dans la limite indiquée.';

  @override
  String get pricingNameError => 'Donnez un nom à ce coût.';

  @override
  String get pricingRetry => 'Recalculer';

  @override
  String get pricingFailed =>
      'Calcul indisponible. Vos chiffres sont conservés ici. Veuillez réessayer.';

  @override
  String get pricingAccessFailed =>
      'Impossible de vérifier l’accès Pro. Veuillez réessayer.';

  @override
  String get pricingChecking => 'Vérification de l’accès…';

  @override
  String get pricingProOnly =>
      'Ce calculateur est réservé aux agences avec un forfait Pro actif.';

  @override
  String get pricingBack => 'Retour à l’accueil agence';

  @override
  String get pricingCalculating => 'Calcul en cours…';

  @override
  String get pricingCreateTrip => 'Créer un voyage à ce prix';

  @override
  String get pricingDraftNotice =>
      'Seuls le prix et la capacité d’un nouveau brouillon seront préremplis. Rien n’est publié.';

  @override
  String get pricingMaxCosts =>
      'Vous pouvez ajouter jusqu’à 30 postes de coût.';

  @override
  String get pricingOneCost => 'Conservez au moins un poste de coût.';

  @override
  String get pricingRange => 'Voyageurs : 1–500 · Quantité : 1–1 000';

  @override
  String get pricingDiscardTitle => 'Quitter ce budget ?';

  @override
  String get pricingDiscardBody =>
      'Cette estimation n’est pas enregistrée. Votre budget sera effacé.';

  @override
  String get pricingLeave => 'Quitter';

  @override
  String get pricingStay => 'Continuer';

  @override
  String get pricingPriceLimit =>
      'Ce prix de vente dépasse la limite de 1 000 000 000 DZD du calculateur. Réduisez les coûts ou testez un prix inférieur avant de créer un voyage.';

  @override
  String get guestAgencyFeatures =>
      'Publiez des voyages, créez des formulaires, examinez les demandes de réservation et enregistrez les présences.';

  @override
  String get guestAgencyRegister => 'Inscrire mon agence';

  @override
  String get tripDelete => 'Supprimer le voyage';

  @override
  String get tripDeletePrompt =>
      'Supprimer ce voyage de vos offres ? Cette action est définitive.';

  @override
  String get tripDeleteError =>
      'Impossible de supprimer ce voyage. Actualisez et réessayez.';

  @override
  String get tripDeleteConflict =>
      'Ce voyage a commencé ou possède un historique à conserver. Vous pouvez encore l’annuler si son statut le permet.';

  @override
  String get tripDeleteOffline =>
      'Connectez-vous à Internet pour supprimer un voyage.';

  @override
  String get mapSearch => 'Rechercher un lieu ou une adresse';

  @override
  String get mapMove => 'Déplacez la carte pour placer le repère';

  @override
  String get mapReview => 'Vérifier le lieu';

  @override
  String get mapConfirm => 'Confirmer le lieu';

  @override
  String get mapAgency => 'Utiliser l’adresse de l’agence';

  @override
  String get mapReturn => 'Revenir au lieu initial';

  @override
  String get mapUnavailable =>
      'La recherche d’adresse est indisponible. Vous pouvez choisir un point sur la carte.';

  @override
  String get mapNoResults => 'Aucun lieu trouvé. Essayez un autre nom.';

  @override
  String get mapManual =>
      'Vérifiez le repère et complétez les informations manquantes.';

  @override
  String get mapReconfirm =>
      'L’adresse a changé. Replacez le repère pour enregistrer un lieu précis.';

  @override
  String get mapReference => 'Choisir votre point de référence';

  @override
  String get mapReferenceHint =>
      'Les distances utilisent le point choisi sur la carte, sans GPS.';

  @override
  String get mapReferenceClear => 'Effacer le point de référence';

  @override
  String get mapReferenceChange => 'Modifier le point de référence';

  @override
  String get mapNearest => 'Départs proches';

  @override
  String mapDistance(String km) {
    return 'Départ à environ $km km';
  }

  @override
  String get mapOffline =>
      'Pages enregistrées pour ce point et ces filtres. Certains voyages peuvent manquer.';

  @override
  String get mapDepartTitle => 'Choisir le lieu de départ';

  @override
  String get mapDestTitle => 'Choisir la destination';

  @override
  String get mapSelected => 'Point sélectionné';

  @override
  String get mapZoomIn => 'Agrandir';

  @override
  String get mapZoomOut => 'Réduire';
}
