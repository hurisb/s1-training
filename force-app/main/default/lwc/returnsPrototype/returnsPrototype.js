import { LightningElement } from 'lwc';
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
import outsideWindow from '@salesforce/label/c.ReturnPrototype_OutsideWindow';
import shippedAge from '@salesforce/label/c.ReturnPrototype_ShippedAge';
import maxQuantity from '@salesforce/label/c.ReturnPrototype_MaxQuantity';
import feePreview from '@salesforce/label/c.ReturnPrototype_FeePreview';
import feeZero from '@salesforce/label/c.ReturnPrototype_FeeZero';
import standardAccount from '@salesforce/label/c.ReturnPrototype_StandardAccount';
import standardFeeUnknown from '@salesforce/label/c.ReturnPrototype_StandardFeeUnknown';
import standardAccountNote from '@salesforce/label/c.ReturnPrototype_StandardAccountNote';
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
import {
    isEligibleByShipAge,
    isValidRequestedQuantity,
    setSourceLineQuantity,
    setSourceLineSelection,
    canContinueToSubmission,
    canSubmitRequest,
    getPreviousStep,
    clearInvalidQuantityLine
} from './returnsPrototypeUtils';

const RETURN_WINDOW_DAYS = 30;
const SAMPLE_ACCOUNT = Object.freeze({
    name: 'Brightline Mechanical',
    buyer: 'Carla Mendes',
    terms: 'Net 30',
    restockingFeePercent: 0,
    restockingFeeState: 'confirmed'
});

// These are prototype fixtures, not Salesforce records or ERP line numbers.
const SAMPLE_ORDER_LINES = Object.freeze([
    Object.freeze({
        id: 'demo-chm-line',
        sampleLineNumber: 1,
        productName: 'Aerosol lubricant',
        category: 'CHM',
        shippedQuantity: 4,
        unitLabel: 'cases',
        daysSinceShip: 12,
        requiresDropoff: true
    }),
    Object.freeze({
        id: 'demo-fst-line-1',
        sampleLineNumber: 2,
        productName: 'Fittings',
        category: 'FST',
        shippedQuantity: 50,
        unitLabel: 'units',
        daysSinceShip: 12,
        requiresDropoff: false
    }),
    Object.freeze({
        id: 'demo-fst-line-2',
        sampleLineNumber: 3,
        productName: 'Fittings',
        category: 'FST',
        shippedQuantity: 10,
        unitLabel: 'units',
        daysSinceShip: 12,
        requiresDropoff: false
    }),
    Object.freeze({
        id: 'demo-pwr-line',
        sampleLineNumber: 4,
        productName: 'Serialized cordless drill',
        category: 'PWR',
        shippedQuantity: 1,
        unitLabel: 'drill',
        daysSinceShip: 40,
        requiresDropoff: false
    })
]);

const LABELS = {
    title, subtitle, demoTag, checkStep, submitStep, orderHistory, policyWindow,
    buyerLabel, termsLabel, brightlineContract, eligibleLabel, notEligibleLabel,
    outsideWindow, shippedAge, maxQuantity, feePreview, feeZero, standardAccount,
    standardFeeUnknown, standardAccountNote, hazmatDropoff, noReturnAll,
    continueLabel, requestHeading, reasonLabel, reasonPlaceholder, submitButton,
    pending, pendingDetails, noRma, selectedCountLabel, backLabel,
    selectionRequired, sampleDataNote, accountFeeComparison, orderTypeNote,
    sampleSourceLine, selectLineLabel, quantityLineLabel
};

function format(label, value) {
    return label.replace('{0}', String(value));
}

function formatLineLabel(label, productName, sampleLineNumber) {
    return label.replace('{0}', productName).replace('{1}', String(sampleLineNumber));
}

export default class ReturnsPrototype extends LightningElement {
    currentStep = 'eligibility';
    account = SAMPLE_ACCOUNT;
    reason = '';
    submitted = false;
    attemptedContinue = false;
    invalidQuantityLineIds = [];
    lines = SAMPLE_ORDER_LINES.map((line) => ({
        ...line,
        eligible: isEligibleByShipAge(line.daysSinceShip, RETURN_WINDOW_DAYS),
        selected: false,
        requestedQuantity: 1
    }));

    get labels() {
        return LABELS;
    }

    get isEligibilityStep() {
        return this.currentStep === 'eligibility';
    }

    get decoratedLines() {
        return this.lines.map((line) => ({
            ...line,
            statusClass: line.eligible ? 'status eligible' : 'status ineligible',
            statusLabel: line.eligible ? eligibleLabel : notEligibleLabel,
            shippedText: format(shippedAge, line.daysSinceShip),
            sampleSourceLineText: format(sampleSourceLine, line.sampleLineNumber),
            checkboxLabel: formatLineLabel(selectLineLabel, line.productName, line.sampleLineNumber),
            quantityFieldLabel: formatLineLabel(quantityLineLabel, line.productName, line.sampleLineNumber),
            maxQuantityText: format(maxQuantity, line.shippedQuantity),
            ineligibleReason: line.eligible ? '' : outsideWindow,
            feeText: this.account.restockingFeeState === 'confirmed' && this.account.restockingFeePercent === 0
                ? feeZero
                : standardFeeUnknown,
            quantityDisabled: !line.selected
        }));
    }

    get selectedLines() {
        return this.decoratedLines.filter((line) => line.selected && line.eligible);
    }

    get hasInvalidSelectedQuantity() {
        return this.lines.some((line) => line.selected && this.invalidQuantityLineIds.includes(line.id));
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
        if (!isValidRequestedQuantity(requested, line.shippedQuantity)) {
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
