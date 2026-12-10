export function isEligibleByShipAge(daysSinceShip, windowDays) {
    return Number.isFinite(daysSinceShip)
        && Number.isFinite(windowDays)
        && daysSinceShip >= 0
        && daysSinceShip <= windowDays;
}

export function isValidRequestedQuantity(requestedQuantity, shippedQuantity) {
    return Number.isInteger(requestedQuantity)
        && Number.isInteger(shippedQuantity)
        && shippedQuantity > 0
        && requestedQuantity >= 1
        && requestedQuantity <= shippedQuantity;
}

export function setSourceLineSelection(lines, lineId, selected) {
    return lines.map((line) => line.id === lineId
        ? { ...line, selected: selected && line.eligible }
        : line);
}

export function setSourceLineQuantity(lines, lineId, requestedQuantity) {
    return lines.map((line) => line.id === lineId
        ? { ...line, requestedQuantity }
        : line);
}

export function clearInvalidQuantityLine(invalidLineIds, lineId) {
    return invalidLineIds.filter((invalidLineId) => invalidLineId !== lineId);
}

export function canContinueToSubmission(selectedLineCount, hasInvalidQuantity) {
    return selectedLineCount > 0 && !hasInvalidQuantity;
}

export function canSubmitRequest(isSubmitted, selectedLineCount, hasInvalidQuantity) {
    return !isSubmitted && selectedLineCount > 0 && !hasInvalidQuantity;
}

export function getPreviousStep(currentStep) {
    return currentStep === 'submission' ? 'eligibility' : currentStep;
}
