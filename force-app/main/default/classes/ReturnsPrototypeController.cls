public with sharing class ReturnsPrototypeController {
    private static final String BRIGHTLINE_ACCOUNT_NAME = 'Brightline Mechanical';
    private static final String BRIGHTLINE_ORDER_NAME = 'DEMO-ORD-0001';
    private static final String STANDARD_ACCOUNT_NAME = 'Keller Facilities Group (standard fee unverified)';
    private static final Integer RETURN_WINDOW_DAYS = 30;
    private static final Date DEMO_AS_OF_DATE = Date.newInstance(2026, 12, 11);
    private static final Set<String> NONRETURNABLE_CATEGORIES = new Set<String>{ 'CTL', 'SPO' };
    @TestVisible private static String testOrderName;

    @AuraEnabled(cacheable=true)
    public static DemoScenario loadScenario() {
        String orderName = BRIGHTLINE_ORDER_NAME;
        if (Test.isRunningTest() && testOrderName != null) {
            orderName = testOrderName;
        }
        return loadScenarioForExpectedLines(orderName);
    }

    @TestVisible
    private static DemoScenario loadScenarioForExpectedLines(String requestedOrderName) {
        List<Pinewick_Demo_Account__c> brightlineAccounts = [
            SELECT Id, Name, Account_Terms__c, Buyer_Name__c, Restocking_Fee_Pct__c
            FROM Pinewick_Demo_Account__c
            WHERE Name = :BRIGHTLINE_ACCOUNT_NAME
            WITH USER_MODE
            LIMIT 2
        ];
        List<Pinewick_Demo_Account__c> standardAccounts = [
            SELECT Id, Name, Account_Terms__c, Buyer_Name__c, Restocking_Fee_Pct__c
            FROM Pinewick_Demo_Account__c
            WHERE Name = :STANDARD_ACCOUNT_NAME
            WITH USER_MODE
            LIMIT 2
        ];
        if (brightlineAccounts.size() != 1 || standardAccounts.size() != 1) {
            throw loadError();
        }

        Pinewick_Demo_Account__c brightline = brightlineAccounts[0];
        Pinewick_Demo_Account__c standardAccount = standardAccounts[0];
        List<Pinewick_Demo_Order__c> orders = [
            SELECT Id, Name, Demo_Account__c
            FROM Pinewick_Demo_Order__c
            WHERE Demo_Account__c = :brightline.Id
            WITH USER_MODE
            LIMIT 2
        ];
        if (orders.size() != 1 || orders[0].Name != requestedOrderName) {
            throw loadError();
        }

        Pinewick_Demo_Order__c demoOrder = orders[0];
        List<Pinewick_Demo_Order_Line__c> sourceLines = [
            SELECT Id, Name, Category_Code__c, Product_Name__c, Ship_Date__c,
                   Shipped_Quantity__c, Unit_Of_Measure__c, Hazmat__c
            FROM Pinewick_Demo_Order_Line__c
            WHERE Demo_Order__c = :demoOrder.Id
            WITH USER_MODE
            ORDER BY Name, Id
            LIMIT 50
        ];
        List<ScenarioLineExpectation> expectations = approvedScenarioLines();
        if (sourceLines.size() != expectations.size()) {
            throw loadError();
        }

        Set<Integer> matchedExpectationIndexes = new Set<Integer>();
        Set<Id> matchedSourceLineIds = new Set<Id>();
        Map<Id, String> displayNamesBySourceLineId = new Map<Id, String>();
        for (Pinewick_Demo_Order_Line__c sourceLine : sourceLines) {
            Integer matchedExpectationIndex;
            for (Integer index = 0; index < expectations.size(); index++) {
                if (!matchedExpectationIndexes.contains(index) && expectations[index].matches(sourceLine)) {
                    matchedExpectationIndex = index;
                    break;
                }
            }
            if (matchedExpectationIndex == null || !matchedSourceLineIds.add(sourceLine.Id)) {
                throw loadError();
            }
            matchedExpectationIndexes.add(matchedExpectationIndex);
            displayNamesBySourceLineId.put(
                sourceLine.Id,
                expectations[matchedExpectationIndex].displayProductName
            );
        }
        if (matchedExpectationIndexes.size() != expectations.size()) {
            throw loadError();
        }

        DemoScenario scenario = new DemoScenario();
        scenario.account = toAccountSummary(brightline);
        scenario.standardAccount = toAccountSummary(standardAccount);
        scenario.orderName = demoOrder.Name;
        scenario.returnWindowDays = RETURN_WINDOW_DAYS;
        scenario.evaluationDateText = String.valueOf(DEMO_AS_OF_DATE);
        scenario.lines = new List<DemoLine>();
        Integer sourceLineNumber = 0;
        for (Pinewick_Demo_Order_Line__c sourceLine : sourceLines) {
            sourceLineNumber++;
            scenario.lines.add(toDemoLine(
                sourceLine,
                sourceLineNumber,
                DEMO_AS_OF_DATE,
                displayNamesBySourceLineId.get(sourceLine.Id)
            ));
        }
        return scenario;
    }

    private static List<ScenarioLineExpectation> approvedScenarioLines() {
        Date recentShipDate = DEMO_AS_OF_DATE.addDays(-12);
        Date olderShipDate = DEMO_AS_OF_DATE.addDays(-40);
        return new List<ScenarioLineExpectation>{
            new ScenarioLineExpectation(
                new Set<String>{ 'Fittings' }, 'Fittings', 'FST', 50, 'each', recentShipDate, false
            ),
            new ScenarioLineExpectation(
                new Set<String>{ 'Aerosol lubricant' }, 'Aerosol lubricant', 'CHM', 4, 'cases', recentShipDate, true
            ),
            new ScenarioLineExpectation(
                new Set<String>{ 'Cordless drill' }, 'Cordless drill', 'PWR', 1, 'each', olderShipDate, false
            ),
            new ScenarioLineExpectation(
                new Set<String>{ 'Cut-to-length hose' }, 'Cut-to-length hose', 'CTL', 30, 'ft', recentShipDate, false
            ),
            new ScenarioLineExpectation(
                new Set<String>{ 'Fittings', 'Fittings (second source line)' },
                'Fittings',
                'FST',
                10,
                'each',
                recentShipDate,
                false
            )
        };
    }

    private static AccountSummary toAccountSummary(Pinewick_Demo_Account__c sourceAccount) {
        AccountSummary result = new AccountSummary();
        result.name = sourceAccount.Name;
        result.buyer = sourceAccount.Buyer_Name__c;
        result.terms = sourceAccount.Account_Terms__c;
        result.restockingFeePercent = sourceAccount.Restocking_Fee_Pct__c;
        result.restockingFeeState = sourceAccount.Restocking_Fee_Pct__c == null ? 'unknown' : 'confirmed';
        return result;
    }

    @TestVisible
    private static DemoLine toDemoLine(Pinewick_Demo_Order_Line__c sourceLine, Integer sourceLineNumber, Date asOfDate) {
        return toDemoLine(sourceLine, sourceLineNumber, asOfDate, sourceLine.Product_Name__c);
    }

    private static DemoLine toDemoLine(
        Pinewick_Demo_Order_Line__c sourceLine,
        Integer sourceLineNumber,
        Date asOfDate,
        String displayProductName
    ) {
        DemoLine result = new DemoLine();
        result.id = sourceLine.Id;
        result.lineName = sourceLine.Name;
        result.sampleLineNumber = sourceLineNumber;
        result.productName = displayProductName;
        result.category = sourceLine.Category_Code__c;
        result.shippedQuantity = sourceLine.Shipped_Quantity__c;
        result.unitLabel = sourceLine.Unit_Of_Measure__c;
        result.requiresDropoff = sourceLine.Hazmat__c;

        if (sourceLine.Ship_Date__c == null) {
            result.daysSinceShip = null;
            result.eligible = false;
            result.ineligibleReason = Label.ReturnPrototype_MissingShipDate;
        } else {
            result.daysSinceShip = sourceLine.Ship_Date__c.daysBetween(asOfDate);
            if (NONRETURNABLE_CATEGORIES.contains(sourceLine.Category_Code__c)) {
                result.eligible = false;
                result.ineligibleReason = Label.ReturnPrototype_NonreturnableReason;
            } else if (result.daysSinceShip < 0 || result.daysSinceShip > RETURN_WINDOW_DAYS) {
                result.eligible = false;
                result.ineligibleReason = Label.ReturnPrototype_OutsideWindow.replace('{0}', String.valueOf(RETURN_WINDOW_DAYS));
            } else {
                result.eligible = true;
            }
        }
        return result;
    }

    private static AuraHandledException loadError() {
        return new AuraHandledException(Label.ReturnPrototype_LoadError);
    }

    private class ScenarioLineExpectation {
        private Set<String> acceptedStoredProductNames;
        private String displayProductName;
        private String categoryCode;
        private Decimal shippedQuantity;
        private String unitOfMeasure;
        private Date shipDate;
        private Boolean hazmat;

        private ScenarioLineExpectation(
            Set<String> acceptedStoredProductNames,
            String displayProductName,
            String categoryCode,
            Decimal shippedQuantity,
            String unitOfMeasure,
            Date shipDate,
            Boolean hazmat
        ) {
            this.acceptedStoredProductNames = acceptedStoredProductNames;
            this.displayProductName = displayProductName;
            this.categoryCode = categoryCode;
            this.shippedQuantity = shippedQuantity;
            this.unitOfMeasure = unitOfMeasure;
            this.shipDate = shipDate;
            this.hazmat = hazmat;
        }

        private Boolean matches(Pinewick_Demo_Order_Line__c line) {
            return acceptedStoredProductNames.contains(line.Product_Name__c)
                && line.Category_Code__c == categoryCode
                && line.Shipped_Quantity__c == shippedQuantity
                && line.Unit_Of_Measure__c == unitOfMeasure
                && line.Ship_Date__c == shipDate
                && line.Hazmat__c == hazmat;
        }
    }

    public class DemoScenario {
        @AuraEnabled public AccountSummary account { get; set; }
        @AuraEnabled public AccountSummary standardAccount { get; set; }
        @AuraEnabled public String orderName { get; set; }
        @AuraEnabled public Integer returnWindowDays { get; set; }
        @AuraEnabled public String evaluationDateText { get; set; }
        @AuraEnabled public List<DemoLine> lines { get; set; }
    }

    public class AccountSummary {
        @AuraEnabled public String name { get; set; }
        @AuraEnabled public String buyer { get; set; }
        @AuraEnabled public String terms { get; set; }
        @AuraEnabled public Decimal restockingFeePercent { get; set; }
        @AuraEnabled public String restockingFeeState { get; set; }
    }

    public class DemoLine {
        @AuraEnabled public Id id { get; set; }
        @AuraEnabled public String lineName { get; set; }
        @AuraEnabled public Integer sampleLineNumber { get; set; }
        @AuraEnabled public String productName { get; set; }
        @AuraEnabled public String category { get; set; }
        @AuraEnabled public Decimal shippedQuantity { get; set; }
        @AuraEnabled public String unitLabel { get; set; }
        @AuraEnabled public Integer daysSinceShip { get; set; }
        @AuraEnabled public Boolean requiresDropoff { get; set; }
        @AuraEnabled public Boolean eligible { get; set; }
        @AuraEnabled public String ineligibleReason { get; set; }
    }
}
