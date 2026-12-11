import { LightningElement, wire } from 'lwc';
import loadScenario from '@salesforce/apex/ReturnsPrototypeController.loadScenario';
import title from '@salesforce/label/c.ReturnPrototype_Title';
import subtitle from '@salesforce/label/c.ReturnPrototype_Subtitle';
import demoTag from '@salesforce/label/c.ReturnPrototype_DemoTag';
import checkStep from '@salesforce/label/c.ReturnPrototype_CheckStep';
import submitStep from '@salesforce/label/c.ReturnPrototype_SubmitStep';
import orderHistory from '@salesforce/label/c.ReturnPrototype_OrderHistory';
import policyWindow from '@salesforce/label/c.ReturnPrototype_PolicyWindow';
import buyerLabel from '@salesforce/label/c.ReturnPrototype_BuyerLabel';
import termsLabel from '@salesforce/label/c.ReturnPrototype_TermsLabel';
import brightlineContract from '@salesforce/label/c.ReturnPrototype_BrightlineContract';
import eligibleLabel from '@salesforce/label/c.ReturnPrototype_Eligible';
import notEligibleLabel from '@salesforce/label/c.ReturnPrototype_NotEligible';
import shippedAge from '@salesforce/label/c.ReturnPrototype_ShippedAge';
import missingShipDate from '@salesforce/label/c.ReturnPrototype_MissingShipDate';
import maxQuantity from '@salesforce/label/c.ReturnPrototype_MaxQuantity';
import feePreview from '@salesforce/label/c.ReturnPrototype_FeePreview';
import feeZero from '@salesforce/label/c.ReturnPrototype_FeeZero';
import standardFeeUnknown from '@salesforce/label/c.ReturnPrototype_StandardFeeUnknown';
import standardAccountNote from '@salesforce/label/c.ReturnPrototype_StandardAccountNote';
import knownRateNote from '@salesforce/label/c.ReturnPrototype_KnownRateNote';
import feeStateConfirmed from '@salesforce/label/c.ReturnPrototype_FeeStateConfirmed';
import feeStatus from '@salesforce/label/c.ReturnPrototype_FeeStatus';
import feeStateUnknown from '@salesforce/label/c.ReturnPrototype_FeeStateUnknown';
import feeRateNoAmount from '@salesforce/label/c.ReturnPrototype_FeeRateNoAmount';
import hazmatDropoff from '@salesforce/label/c.ReturnPrototype_HazmatDropoff';
import noReturnAll from '@salesforce/label/c.ReturnPrototype_NoReturnAll';
import continueLabel from '@salesforce/label/c.ReturnPrototype_Continue';
import requestHeading from '@salesforce/label/c.ReturnPrototype_RequestHeading';
import reasonLabel from '@salesforce/label/c.ReturnPrototype_ReasonLabel';
import reasonPlaceholder from '@salesforce/label/c.ReturnPrototype_ReasonPlaceholder';
import submitButton from '@salesforce/label/c.ReturnPrototype_SubmitButton';
import pending from '@salesforce/label/c.ReturnPrototype_Pending';
import pendingDetails from '@salesforce/label/c.ReturnPrototype_PendingDetails';
import noRma from '@salesforce/label/c.ReturnPrototype_NoRma';
import selectedCountLabel from '@salesforce/label/c.ReturnPrototype_SelectedCount';
import backLabel from '@salesforce/label/c.ReturnPrototype_Back';
import selectionRequired from '@salesforce/label/c.ReturnPrototype_SelectionRequired';
import sampleDataNote from '@salesforce/label/c.ReturnPrototype_SampleDataNote';
import accountFeeComparison from '@salesforce/label/c.ReturnPrototype_AccountFeeComparison';
import orderTypeNote from '@salesforce/label/c.ReturnPrototype_OrderTypeNote';
import sampleSourceLine from '@salesforce/label/c.ReturnPrototype_SampleSourceLine';
import selectLineLabel from '@salesforce/label/c.ReturnPrototype_SelectLine';
import quantityLineLabel from '@salesforce/label/c.ReturnPrototype_QuantityLine';
import quantityInvalid from '@salesforce/label/c.ReturnPrototype_QuantityInvalid';
import loading from '@salesforce/label/c.ReturnPrototype_Loading';
import loadError from '@salesforce/label/c.ReturnPrototype_LoadError';
import {
    isValidRequestedQuantity,
    setSourceLineQuantity,
    setSourceLineSelection,
    canContinueToSubmission,
    canSubmitRequest,
    getPreviousStep,
    clearInvalidQuantityLine
} from './returnsPrototypeUtils';

const LABELS = {
    title, subtitle, demoTag, checkStep, submitStep, orderHistory, policyWindow,
    buyerLabel, termsLabel, brightlineContract, eligibleLabel, notEligibleLabel,
    shippedAge, missingShipDate, maxQuantity, feePreview, feeZero,
    standardFeeUnknown, standardAccountNote, knownRateNote, feeStateConfirmed,
    feeStateUnknown, feeStatus, feeRateNoAmount, hazmatDropoff,
    noReturnAll, continueLabel, requestHeading, reasonLabel, reasonPlaceholder,
    submitButton, pending, pendingDetails, noRma, selectedCountLabel, backLabel,
    selectionRequired, sampleDataNote, accountFeeComparison, orderTypeNote,
    sampleSourceLine, selectLineLabel, quantityLineLabel, loading, loadError
};

function format(label, value) {
    return label.replace('{0}', String(value));
}

function formatLineLabel(label, productName, sampleLineNumber) {
    return label.replace('{0}', productName).replace('{1}', String(sampleLineNumber));
}

function getAccountFeeText(account) {
    if (account.restockingFeeState === 'unknown' || account.restockingFeePercent === null || account.restockingFeePercent === undefined) {
        return standardFeeUnknown;
    }
    if (Number(account.restockingFeePercent) === 0) {
        return feeZero;
    }
    return format(feeRateNoAmount, account.restockingFeePercent);
}

export default class ReturnsPrototype extends LightningElement {
    currentStep = 'eligibility';
    account;
    standardAccount;
    orderName;
    returnWindowDays;
    evaluationDateText;
    lines = [];
    reason = '';
    submitted = false;
    attemptedContinue = false;
    isLoading = true;
    loadErrorMessage = '';
    invalidQuantityLineIds = [];

    @wire(loadScenario)
    wiredScenario({ data, error }) {
        if (data) {
            this.account = data.account;
            this.standardAccount = data.standardAccount;
            this.orderName = data.orderName;
            this.returnWindowDays = data.returnWindowDays;
            this.evaluationDateText = data.evaluationDateText;
            this.lines = (data.lines || []).map((line) => ({
                ...line,
                selected: false,
                requestedQuantity: Number(line.shippedQuantity) > 0 ? 1 : 0
            }));
            this.loadErrorMessage = '';
            this.isLoading = false;
        } else if (error) {
            this.account = undefined;
            this.standardAccount = undefined;
            this.orderName = undefined;
            this.evaluationDateText = undefined;
            this.lines = [];
            this.loadErrorMessage = loadError;
            this.isLoading = false;
        }
    }

    get labels() {
        return LABELS;
    }

    get policyWindowText() {
        return format(policyWindow, this.returnWindowDays);
    }

    get sampleDataNoteText() {
        return format(sampleDataNote, this.evaluationDateText);
    }

    get isEligibilityStep() {
        return this.currentStep === 'eligibility';
    }

    get decoratedLines() {
        return this.lines.map((line) => ({
            ...line,
            statusClass: line.eligible ? 'status eligible' : 'status ineligible',
            statusLabel: line.eligible ? eligibleLabel : notEligibleLabel,
            shippedText: line.daysSinceShip === null || line.daysSinceShip === undefined
                ? missingShipDate
                : format(shippedAge, line.daysSinceShip),
            sampleSourceLineText: format(sampleSourceLine, line.lineName),
            checkboxLabel: formatLineLabel(selectLineLabel, line.productName, line.sampleLineNumber),
            quantityFieldLabel: formatLineLabel(quantityLineLabel, line.productName, line.sampleLineNumber),
            maxQuantityText: format(maxQuantity, line.shippedQuantity),
            feeText: getAccountFeeText(this.account),
            quantityInvalid: line.selected && (this.invalidQuantityLineIds.includes(line.id)
                || !isValidRequestedQuantity(Number(line.requestedQuantity), Number(line.shippedQuantity))),
            quantityInvalidText: format(quantityInvalid, Number(line.shippedQuantity) || 0),
            quantityDisabled: !line.selected
        }));
    }

    get selectedLines() {
        return this.decoratedLines.filter((line) => line.selected && line.eligible);
    }

    get hasInvalidSelectedQuantity() {
        return this.decoratedLines.some((line) => line.quantityInvalid);
    }

    get continueDisabled() {
        return !canContinueToSubmission(this.selectedLines.length, this.hasInvalidSelectedQuantity);
    }

    get submitDisabled() {
        return !canSubmitRequest(this.submitted, this.selectedLines.length, this.hasInvalidSelectedQuantity);
    }

    get selectionRequired() {
        return this.attemptedContinue && this.selectedLines.length === 0;
    }

    get isHazmatSelected() {
        return this.selectedLines.some((line) => line.requiresDropoff);
    }

    get selectedCountText() {
        return format(selectedCountLabel, this.selectedLines.length);
    }

    get brightlineFeeText() {
        return getAccountFeeText(this.account);
    }

    get brightlineFeeStatusText() {
        return `${brightlineContract}: ${this.account.restockingFeeState === 'unknown' ? feeStateUnknown : feeStateConfirmed}`;
    }

    get brightlineFeeCardClass() {
        return this.account.restockingFeeState === 'unknown' ? 'fee-card unknown' : 'fee-card confirmed';
    }

    get standardFeeText() {
        return getAccountFeeText(this.standardAccount);
    }

    get standardFeeStatusText() {
        return `${feeStatus}: ${this.standardAccount.restockingFeeState === 'unknown' ? feeStateUnknown : feeStateConfirmed}`;
    }

    get standardFeeCardClass() {
        return this.standardAccount.restockingFeeState === 'unknown' ? 'fee-card unknown' : 'fee-card confirmed';
    }

    get standardFeeNoteText() {
        return this.standardAccount.restockingFeeState === 'unknown' ? standardAccountNote : knownRateNote;
    }

    handleLineToggle(event) {
        const lineId = event.target.dataset.lineId;
        const selected = event.target.checked;
        if (!selected) {
            const line = this.lines.find((item) => item.id === lineId);
            const quantityInput = Array.from(this.template.querySelectorAll('lightning-input.quantity'))
                .find((input) => input.dataset.lineId === lineId);
            if (quantityInput && line) {
                quantityInput.setCustomValidity('');
                quantityInput.value = String(line.requestedQuantity);
                quantityInput.reportValidity();
            }
            this.invalidQuantityLineIds = clearInvalidQuantityLine(this.invalidQuantityLineIds, lineId);
        }
        this.lines = setSourceLineSelection(this.lines, lineId, selected);
    }

    handleQuantityChange(event) {
        const input = event.target;
        const lineId = input.dataset.lineId;
        const line = this.lines.find((item) => item.id === lineId);
        const requested = Number(input.value);
        if (!line) {
            return;
        }
        if (!isValidRequestedQuantity(requested, Number(line.shippedQuantity))) {
            input.setCustomValidity(format(quantityInvalid, line.shippedQuantity));
            input.reportValidity();
            this.invalidQuantityLineIds = [...new Set([...this.invalidQuantityLineIds, lineId])];
            return;
        }
        input.setCustomValidity('');
        input.reportValidity();
        this.invalidQuantityLineIds = this.invalidQuantityLineIds.filter((id) => id !== lineId);
        this.lines = setSourceLineQuantity(this.lines, lineId, requested);
    }

    goToSubmission() {
        this.attemptedContinue = true;
        if (!this.continueDisabled) {
            this.currentStep = 'submission';
        }
    }

    goToEligibility() {
        this.currentStep = getPreviousStep(this.currentStep);
    }

    handleReasonChange(event) {
        this.reason = event.target.value;
    }

    handleSubmit() {
        if (this.submitDisabled) {
            return;
        }
        // Prototype-only local state transition: no record or external request is created.
        this.submitted = true;
    }
}